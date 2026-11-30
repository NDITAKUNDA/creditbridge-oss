using creditbridgebackend.Enums;
using creditbridgebackend.Models;
using Microsoft.EntityFrameworkCore;
using System.Text.RegularExpressions;

namespace creditbridgebackend.Services
{
    /// <summary>
    /// Detects duplicate / fraudulent transactions using a three-tier pipeline:
    ///
    ///  Tier 1 – ExternalId match (confidence 1.00) same ExternalTransactionId
    ///  Tier 2 – Exact metadata match (confidence 0.95)  same amount+direction+receiver within 5 min
    ///  Tier 3 – Amount+receiver (same day) (confidence 0.80)
    ///  Tier 4 – SMS content similarity  (confidence 0.65–0.99 based on Jaccard score)
    ///
    /// Only pairs that exceed the per-tier threshold are persisted.
    /// </summary>
    public class DuplicateDetectionService : IDuplicateDetectionService
    {
        private readonly dbContext db;

        private const int ExactWindowMinutes = 5;
        private const double SmsJaccardThreshold = 0.72;  // minimum similarity to flag via SMS content

        public DuplicateDetectionService(dbContext _db)
        {
            db = _db;
        }

        public async Task<List<TransactionDuplicate>> DetectDuplicatesForUserAsync(int userId, int detectedBy)
        {
            var transactions = await db.Transactions
                .AsNoTracking()
                .Where(t => t.UserId == userId && !t.IsDeleted)
                .OrderBy(t => t.Date)
                .ToListAsync();

            var newDuplicates = new List<TransactionDuplicate>();

            for (int i = 0; i < transactions.Count; i++)
            {
                for (int j = i + 1; j < transactions.Count; j++)
                {
                    var a = transactions[i];
                    var b = transactions[j];

                    // Skip pairs that are already recorded
                    bool alreadyRecorded = await db.TransactionDuplicates
                        .AnyAsync(d => !d.IsDeleted && ((d.OriginalTransactionId == a.Id && d.SuspectedDuplicateTransactionId == b.Id) ||
                        (d.OriginalTransactionId == b.Id && d.SuspectedDuplicateTransactionId == a.Id)));

                    if (alreadyRecorded) continue;

                    var (isSuspect, score, method) = EvaluatePair(a, b);
                    if (!isSuspect) continue;

                    var duplicate = await PersistDuplicateAsync(userId, a.Id, b.Id, score, method, detectedBy);
                    newDuplicates.Add(duplicate);

                    // Flag the suspected duplicate transaction
                    var txToFlag = await db.Transactions.FindAsync(b.Id);
                    if (txToFlag != null && !txToFlag.IsDuplicateFlagged)
                    {
                        txToFlag.IsDuplicateFlagged = true;
                        txToFlag.DuplicateGroupId = duplicate.Id;
                        txToFlag.UpdatedAt = DateTime.Now;
                    }
                }
            }

            await db.SaveChangesAsync();
            return newDuplicates;
        }

        public async Task<TransactionDuplicate?> CheckSingleTransactionAsync(Transaction incoming, int detectedBy)
        {
            var existing = await db.Transactions
                .AsNoTracking()
                .Where(t => t.UserId == incoming.UserId && !t.IsDeleted && t.Id != incoming.Id)
                .ToListAsync();

            foreach (var candidate in existing)
            {
                var (isSuspect, score, method) = EvaluatePair(candidate, incoming);
                if (!isSuspect) continue;

                // Don't re-record if it already exists
                bool recorded = await db.TransactionDuplicates
                    .AnyAsync(d => !d.IsDeleted && ((d.OriginalTransactionId == candidate.Id && d.SuspectedDuplicateTransactionId == incoming.Id) ||
                    (d.OriginalTransactionId == incoming.Id && d.SuspectedDuplicateTransactionId == candidate.Id)));
                if (recorded) continue;

                return await PersistDuplicateAsync(incoming.UserId, candidate.Id, incoming.Id, score, method, detectedBy);
            }

            return null;
        }

        public async Task<TransactionDuplicate> ManualFlagAsync(int originalId, int suspectedId, int flaggedBy)
        {
            var original = await db.Transactions.FindAsync(originalId) ?? throw new ArgumentException($"Transaction {originalId} not found.");
            var suspected = await db.Transactions.FindAsync(suspectedId) ?? throw new ArgumentException($"Transaction {suspectedId} not found.");

            var duplicate = await PersistDuplicateAsync(original.UserId, originalId, suspectedId, 1.0, DuplicateDetectionMethod.ManualFlag, flaggedBy);

            suspected.IsDuplicateFlagged = true;
            suspected.DuplicateGroupId = duplicate.Id;
            suspected.UpdatedAt = DateTime.Now;

            await db.SaveChangesAsync();
            return duplicate;
        }

        public async Task<TransactionDuplicate> ReviewDuplicateAsync(int duplicateId, bool isConfirmed, int reviewedBy)
        {
            var duplicate = await db.TransactionDuplicates.FindAsync(duplicateId)
                ?? throw new ArgumentException($"Duplicate record {duplicateId} not found.");

            duplicate.IsReviewed = true;
            duplicate.IsConfirmedDuplicate = isConfirmed;
            duplicate.ReviewedBy = reviewedBy;
            duplicate.ReviewedAt = DateTime.Now;
            duplicate.UpdatedAt = DateTime.Now;

            // If dismissed, unflag the suspected transaction
            if (!isConfirmed)
            {
                var tx = await db.Transactions.FindAsync(duplicate.SuspectedDuplicateTransactionId);
                if (tx != null)
                {
                    tx.IsDuplicateFlagged = false;
                    tx.DuplicateGroupId = null;
                    tx.UpdatedAt = DateTime.Now;
                }
            }

            await db.SaveChangesAsync();
            return duplicate;
        }

        public async Task<List<TransactionDuplicate>> GetDuplicatesForUserAsync(int userId)
        {
            return await db.TransactionDuplicates
                .Include(d => d.OriginalTransaction)
                .Include(d => d.SuspectedDuplicateTransaction)
                .Where(d => d.UserId == userId && !d.IsDeleted)
                .OrderByDescending(d => d.CreatedDate)
                .ToListAsync();
        }

        private static (bool isSuspect, double score, DuplicateDetectionMethod method) EvaluatePair(Transaction a, Transaction b)
        {
            // Tier 1: Identical ExternalTransactionId
            if (!string.IsNullOrWhiteSpace(a.ExternalTransactionId) && !string.IsNullOrWhiteSpace(b.ExternalTransactionId) && a.ExternalTransactionId.Equals(b.ExternalTransactionId, StringComparison.OrdinalIgnoreCase))
            {
                return (true, 1.0, DuplicateDetectionMethod.ExternalId);
            }

            // Tier 2: Exact metadata — same amount, direction, receiver, within ExactWindowMinutes
            if (a.Amount == b.Amount && a.Direction == b.Direction && SameReceiver(a.ReceiverPhone, b.ReceiverPhone) && Math.Abs((a.Date - b.Date).TotalMinutes) <= ExactWindowMinutes)
            {
                return (true, 0.95, DuplicateDetectionMethod.ExactMetadata);
            }

            // Tier 3: Same amount + receiver on the same calendar day
            if (a.Amount == b.Amount && a.Direction == b.Direction && SameReceiver(a.ReceiverPhone, b.ReceiverPhone) && a.Date.Date == b.Date.Date)
            {
                return (true, 0.80, DuplicateDetectionMethod.AmountAndReceiver);
            }

            // Tier 4: SMS content Jaccard similarity — only compare if both have raw messages
            if (!string.IsNullOrWhiteSpace(a.RawMessage) && !string.IsNullOrWhiteSpace(b.RawMessage))
            {
                if (a.Date.Date == b.Date.Date)
                {
                    double jaccardScore = ComputeJaccardSimilarity(NormalizeSms(a.RawMessage), NormalizeSms(b.RawMessage));

                    if (jaccardScore >= SmsJaccardThreshold)
                        return (true, jaccardScore, DuplicateDetectionMethod.SmsContent);
                }
            }

            return (false, 0, default);
        }

        #region Helpers

        private static string NormalizeSms(string raw)
        {
            var s = raw.ToLowerInvariant();
            // Replace monetary amounts  e.g. "USD 12.50", "$12.50", "usd12.50"
            s = Regex.Replace(s, @"\b(usd|zwl|zig)?\s*\d+[\.,]\d{0,2}\b", "__AMT__");
            // Replace phone numbers
            s = Regex.Replace(s, @"\b0\d{9}\b", "__PHONE__");
            // Remove non-alphanumeric (keep spaces)
            s = Regex.Replace(s, @"[^a-z0-9\s_]", " ");
            return Regex.Replace(s, @"\s+", " ").Trim();
        }

        private static double ComputeJaccardSimilarity(string textA, string textB)
        {
            var setA = new HashSet<string>(textA.Split(' ', StringSplitOptions.RemoveEmptyEntries));
            var setB = new HashSet<string>(textB.Split(' ', StringSplitOptions.RemoveEmptyEntries));

            if (setA.Count == 0 && setB.Count == 0) return 1.0;
            if (setA.Count == 0 || setB.Count == 0) return 0.0;

            int intersection = setA.Intersect(setB).Count();
            int union = setA.Union(setB).Count();

            return union == 0 ? 0.0 : (double)intersection / union;
        }

        private static bool SameReceiver(string? phoneA, string? phoneB)
        {
            if (string.IsNullOrWhiteSpace(phoneA) && string.IsNullOrWhiteSpace(phoneB))
                return true; // both unknown — treat as matching for metadata check
            if (string.IsNullOrWhiteSpace(phoneA) || string.IsNullOrWhiteSpace(phoneB))
                return false;
            return phoneA.Trim() == phoneB.Trim();
        }

        private async Task<TransactionDuplicate> PersistDuplicateAsync(int userId, int originalId, int suspectedId, double score, DuplicateDetectionMethod method, int createdBy)
        {
            var record = new TransactionDuplicate
            {
                UserId = userId,
                OriginalTransactionId = originalId,
                SuspectedDuplicateTransactionId = suspectedId,
                SimilarityScore = Math.Round(score, 4),
                DetectionMethod = method,
                UpdatedBy = createdBy,
                CreatedDate = DateTime.Now,
                UpdatedAt = DateTime.Now
            };

            db.TransactionDuplicates.Add(record);
            await db.SaveChangesAsync();
            return record;
        }

        #endregion
    }
}
