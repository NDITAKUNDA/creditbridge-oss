using creditbridgebackend.Classes;
using creditbridgebackend.DataContracts.MockProvider;
using creditbridgebackend.Enums;
using creditbridgebackend.Models;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Services
{
    /// <summary>
    /// Simulates the real-time transaction ingestion layer that would, in production,
    /// connect to EcoCash / CABS / OneMoney data APIs.
    /// The random generator uses a deterministic seed per (provider, date-range) so repeated
    /// calls return a reproducible feed — enabling reliable demo and reconciliation tests.
    /// </summary>
    public class MockProviderService : IMockProviderService
    {
        private readonly dbContext db;
        private readonly IDuplicateDetectionService duplicateDetection;

        public MockProviderService(dbContext _db, IDuplicateDetectionService _duplicateDetection)
        {
            db = _db;
            duplicateDetection = _duplicateDetection;
        }

        public Task<MockProviderPollResponse> PollTransactionsAsync(string provider, DateTime from, DateTime to, int count = 20)
        {
            count = Math.Clamp(count, 1, 100);
            var rng = new Random(BuildSeed(provider, from));

            var transactions = Enumerable.Range(0, count)
                .Select(i => GenerateTransaction(provider, from, to, rng, i))
                .OrderBy(t => t.Timestamp)
                .ToList();

            return Task.FromResult(new MockProviderPollResponse
            {
                Provider = provider,
                PollFrom = from,
                PollTo = to,
                TotalCount = transactions.Count,
                Transactions = transactions
            });
        }

        public MockProviderWebhookPayload GenerateWebhookEvent(string provider)
        {
            var rng = new Random();
            var transaction = GenerateTransaction(provider, DateTime.UtcNow.AddMinutes(-2), DateTime.UtcNow, rng, 0);
            return new MockProviderWebhookPayload
            {
                Provider = provider,
                EventType = "transaction.created",
                DeliveredAt = DateTime.UtcNow,
                Data = transaction
            };
        }

        public async Task<ReconciliationResultDto> ReconcileAsync(int userId, string provider, DateTime from, DateTime to)
        {
            var mockFeed = await PollTransactionsAsync(provider, from, to, 50);

            var providerId = ResolveProviderId(provider);
            var storedTxns = await db.Transactions
                .AsNoTracking()
                .Where(t => t.UserId == userId && t.ProviderId == providerId &&
                            t.Date >= from && t.Date <= to && !t.IsDeleted)
                .ToListAsync();

            // Build lookup sets
            var storedExternalIds = storedTxns
                .Where(t => !string.IsNullOrWhiteSpace(t.ExternalTransactionId))
                .Select(t => t.ExternalTransactionId!.ToUpperInvariant())
                .ToHashSet();

            var storedKeys = storedTxns
                .Select(t => $"{t.Amount}|{t.Direction}|{t.Date:yyyyMMddHHmm}")
                .ToHashSet();

            var missing = mockFeed.Transactions
                .Where(mt => !storedExternalIds.Contains(mt.ExternalTransactionId.ToUpperInvariant()))
                .ToList();

            var potentialDuplicates = mockFeed.Transactions
                .Where(mt => storedKeys.Contains($"{mt.Amount}|{(mt.Direction == "In" ? TransactionDirection.In : TransactionDirection.Out)}|{mt.Timestamp:yyyyMMddHHmm}"))
                .ToList();

            return new ReconciliationResultDto
            {
                UserId = userId,
                Provider = provider,
                MockTransactionCount = mockFeed.Transactions.Count,
                ExistingTransactionCount = storedTxns.Count,
                Missing = missing,
                PotentialDuplicates = potentialDuplicates,
                ReconciledAt = DateTime.UtcNow
            };
        }

        public async Task<IngestResultDto> IngestMockTransactionsAsync(int userId, string provider, DateTime from, DateTime to, int importedBy)
        {
            var reconciliation = await ReconcileAsync(userId, provider, from, to);
            var toImport = reconciliation.Missing;

            var result = new IngestResultDto
            {
                UserId = userId,
                Provider = provider
            };

            var providerId = ResolveProviderId(provider);
            var currencyId = 1; // USD

            foreach (var mock in toImport)
            {
                var direction = mock.Direction == "In" ? TransactionDirection.In : TransactionDirection.Out;
                var type = ParseTransactionType(mock.TransactionType);

                var transaction = new Transaction
                {
                    UserId = userId,
                    ProviderId = providerId,
                    Amount = mock.Amount,
                    CurrencyId = currencyId,
                    Date = mock.Timestamp,
                    ReceiverName = mock.ReceiverName,
                    ReceiverPhone = mock.ReceiverPhone,
                    MerchantName = mock.MerchantName,
                    ReferenceNumber = mock.ReferenceNumber,
                    Balance = mock.BalanceAfter,
                    Direction = direction,
                    Type = type,
                    ExternalTransactionId = mock.ExternalTransactionId,
                    RawMessage = mock.RawSmsBody
                };

                // Run duplicate check before saving
                db.Transactions.Add(transaction);
                await db.SaveChangesAsync();

                var duplicate = await duplicateDetection.CheckSingleTransactionAsync(transaction, importedBy);
                if (duplicate != null)
                {
                    result.DuplicatesFlagged++;
                    result.Messages.Add($"Transaction {transaction.ExternalTransactionId} flagged as potential duplicate of #{duplicate.OriginalTransactionId}.");
                }

                result.Imported++;
            }

            result.Skipped = reconciliation.PotentialDuplicates.Count;
            if (result.Skipped > 0)
                result.Messages.Add($"{result.Skipped} transaction(s) skipped — already appear to exist in your records.");

            return result;
        }

        private static MockProviderTransactionDto GenerateTransaction(string provider, DateTime from, DateTime to, Random rng, int index)
        {
            bool isIncoming = rng.NextDouble() > 0.55;
            decimal amount = Math.Round((decimal)(rng.NextDouble() * 150 + 1), 2);
            decimal balance = Math.Round((decimal)(rng.NextDouble() * 300 + 5), 2);
            var timestamp = from.AddSeconds(rng.NextDouble() * (to - from).TotalSeconds);

            var txType = isIncoming ? (rng.NextDouble() > 0.5 ? "PeerToPeer" : "BankTransfer") : PickOutgoingType(rng);

            string? receiverPhone = null;
            string? receiverName = null;
            string? merchantName = null;

            if (!isIncoming && txType == "PeerToPeer")
            {
                receiverPhone = $"077{rng.Next(1000000, 9999999)}";
                receiverName = $"{MockProviderConstants.FirstNames[rng.Next(MockProviderConstants.FirstNames.Length)]} {MockProviderConstants.LastNames[rng.Next(MockProviderConstants.LastNames.Length)]}";
            }
            else if (txType == "MerchantPayment" || txType == "BillPayment")
            {
                merchantName = MockProviderConstants.CommonMerchants[rng.Next(MockProviderConstants.CommonMerchants.Length)];
            }

            var extId = $"{provider.ToUpper().Substring(0, 3)}{timestamp:yyyyMMddHHmmss}{index:D4}";
            var refNo = $"PP{rng.Next(100000000, 999999999)}";

            var sms = BuildSmsSample(provider, isIncoming, amount, balance, receiverName, merchantName, refNo, timestamp);

            return new MockProviderTransactionDto
            {
                ExternalTransactionId = extId,
                Provider = provider,
                Direction = isIncoming ? "In" : "Out",
                Amount = amount,
                Currency = "USD",
                BalanceAfter = balance,
                Timestamp = timestamp,
                ReceiverPhone = receiverPhone,
                ReceiverName = receiverName,
                MerchantName = merchantName,
                ReferenceNumber = refNo,
                TransactionType = txType,
                RawSmsBody = sms
            };
        }

        private static string PickOutgoingType(Random rng)
        {
            var types = new[] { "PeerToPeer", "MerchantPayment", "BillPayment", "Airtime", "CashOut" };
            return types[rng.Next(types.Length)];
        }

        private static string BuildSmsSample(string provider, bool isIncoming, decimal amount, decimal balance,
            string? person, string? merchant, string refNo, DateTime ts)
        {
            return provider.ToLowerInvariant() switch
            {
                "ecocash" when isIncoming =>
                    $"USD{amount} received from {person ?? "Unknown"}. New wallet balance: USD{balance}. Approval Code: {refNo}. {ts:dd/MM/yyyy HH:mm}",
                "ecocash" =>
                    $"USD{amount} sent to {person ?? merchant ?? "Merchant"}. New wallet balance: USD{balance}. Approval Code: {refNo}. {ts:dd/MM/yyyy HH:mm}",
                "cabs" when isIncoming =>
                    $"Your account has been credited with USD{amount}. New balance: USD{balance}. Ref: {refNo}. {ts:dd/MM/yyyy}",
                "cabs" =>
                    $"Your account has been debited with USD{amount}. New balance: USD{balance}. Ref: {refNo}. {ts:dd/MM/yyyy}",
                "onemoney" when isIncoming =>
                    $"You received ${amount} from {person ?? "a sender"}. Balance: ${balance}. TxnID: {refNo}",
                "onemoney" =>
                    $"Transfer of ${amount} to {person ?? merchant ?? "recipient"} successful. Balance: ${balance}. TxnID: {refNo}",
                _ =>
                    $"{provider}: {'$'}{amount} {'c' + (isIncoming ? "redited" : "debited")}. Balance: ${balance}. Ref: {refNo}"
            };
        }

        #region Heplers

        private static int BuildSeed(string provider, DateTime from) =>
            HashCode.Combine(provider.ToUpperInvariant(), from.Year, from.Month, from.Day);

        private static int ResolveProviderId(string provider) => MockProviderConstants.ProviderIds.TryGetValue(provider, out var id) ? id : 1;

        private static TransactionType ParseTransactionType(string type) => type switch
        {
            "PeerToPeer" => TransactionType.PeerToPeer,
            "MerchantPayment" => TransactionType.MerchantPayment,
            "BillPayment" => TransactionType.BillPayment,
            "Airtime" => TransactionType.Airtime,
            "CashIn" => TransactionType.CashIn,
            "CashOut" => TransactionType.CashOut,
            "BankTransfer" => TransactionType.BankTransfer,
            _ => TransactionType.Unknown
        };

        #endregion
    }
}
