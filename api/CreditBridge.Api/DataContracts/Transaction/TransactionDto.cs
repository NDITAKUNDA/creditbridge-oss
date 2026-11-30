
using creditbridgebackend.DataContracts.Currency;
using creditbridgebackend.DataContracts.Provider;
using creditbridgebackend.DataContracts.User;

namespace creditbridgebackend.DataContracts.Transaction
{
    public class TransactionDto
    {
        public int Id { get; set; }
        public int UserId { get; set; }
        public int ProviderId { get; set; }
        public decimal Amount { get; set; }
        public int CurrencyId { get; set; }
        public DateTime Date { get; set; }
        public string? ReceiverName { get; set; }
        public string? ReceiverPhone { get; set; }
        public string? ReferenceNumber { get; set; }
        public string? AccountNumber { get; set; }
        public decimal Balance { get; set; }
        public required string Type { get; set; }
        public required string Category { get; set; }
        public required string MerchantCategoryCode { get; set; }
        public required string Direction { get; set; }
        public bool IsRecurring { get; set; } = false;
        public decimal? Latitude { get; set; }
        public decimal? Longitude { get; set; }
        public string? ExternalTransactionId { get; set; }
        public string? MerchantName { get; set; }
        public string? RawMessage { get; set; }

        public UserDto? User { get; set; }
        public CurrencyDto? Currency { get; set; }
        public ProviderDto? Provider { get; set; }

        public static TransactionDto FromEntity(Models.Transaction transaction)
        {
            return new TransactionDto
            {
                Id = transaction.Id,
                UserId = transaction.UserId,
                ProviderId = transaction.ProviderId,
                Amount = transaction.Amount,
                CurrencyId = transaction.CurrencyId,
                Date = transaction.Date,
                ReceiverName = transaction.ReceiverName,
                ReceiverPhone = transaction.ReceiverPhone,
                ReferenceNumber = transaction.ReferenceNumber,
                AccountNumber = transaction.AccountNumber,
                Balance = transaction.Balance,
                Type = transaction.Type.ToString(),
                Category = transaction.Category.ToString(),
                MerchantCategoryCode = transaction.MerchantCategoryCode.ToString(),
                Direction = transaction.Direction.ToString(),
                IsRecurring = transaction.IsRecurring,
                Latitude = transaction.Latitude,
                Longitude = transaction.Longitude,
                ExternalTransactionId = transaction.ExternalTransactionId,
                MerchantName = transaction.MerchantName,
                RawMessage = transaction.RawMessage,
                User = transaction.User != null ? UserDto.FromEntity(transaction.User) : null,
                Currency = transaction.Currency != null ? CurrencyDto.FromEntity(transaction.Currency) : null,
                Provider = transaction.Provider != null ? ProviderDto.FromEntity(transaction.Provider) : null,
            };
        }
    }
}
