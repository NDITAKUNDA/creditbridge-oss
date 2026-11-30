using System.ComponentModel.DataAnnotations;
using creditbridgebackend.Enums;

namespace creditbridgebackend.DataContracts.Transaction
{
    public class ManipulateTransaction
    {
        public int Id { get; set; }
        public int UserId { get; set; }
        public int ProviderId { get; set; }

        [Range(0.01, (double)decimal.MaxValue, ErrorMessage = "Amount must be greater than 0.")]
        public decimal Amount { get; set; }

        public int CurrencyId { get; set; }
        public DateTime Date { get; set; }
        public string? ReceiverName { get; set; }
        public string? ReceiverPhone { get; set; }
        public string? ReferenceNumber { get; set; }
        public string? AccountNumber { get; set; }
        public decimal Balance { get; set; }
        public TransactionType Type { get; set; }
        public Category Category { get; set; }
        public MerchantCategoryCode MerchantCategoryCode { get; set; }
        public TransactionDirection Direction { get; set; }
        public bool IsRecurring { get; set; } = false;
        public decimal? Latitude { get; set; }
        public decimal? Longitude { get; set; }
        public string? ExternalTransactionId { get; set; }
        public string? MerchantName { get; set; }
        public string? RawMessage { get; set; }
    }
}
