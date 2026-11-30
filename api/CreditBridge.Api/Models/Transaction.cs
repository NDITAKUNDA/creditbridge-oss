using creditbridgebackend.Enums;
using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.Models
{
    public class Transaction
    {
        [Key]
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
        public bool IsDuplicateFlagged { get; set; } = false;
        public int? DuplicateGroupId { get; set; }

        public DateTime CreatedDate { get; set; } = DateTime.Now;
        public DateTime UpdatedAt { get; set; } = DateTime.Now;

        public bool IsDeleted { get; set; } = false;

        public virtual User? User { get; set; }
        public virtual Currency? Currency { get; set; }
        public virtual Provider? Provider { get; set; }
    }
}
