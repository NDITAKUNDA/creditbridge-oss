using creditbridgebackend.Enums;
using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.Models
{
    public class CreditApplication
    {
        [Key]
        public int Id { get; set; }
        public int UserId { get; set; }
        public int LenderId { get; set; }
        public int? CreditScoreId { get; set; }
        public decimal RequestedAmount { get; set; }
        public int CurrencyId { get; set; }
        public CreditApplicationStatus Status { get; set; }
        public string? DecisionNotes { get; set; }
        public DateTime? DecisionDate { get; set; }
        public bool IsDeleted { get; set; } = false;
        public int UpdatedBy { get; set; }
        public DateTime CreatedDate { get; set; } = DateTime.Now;
        public DateTime UpdatedAt { get; set; } = DateTime.Now;

        public virtual User? User { get; set; }
        public virtual Lender? Lender { get; set; }
        public virtual CreditScore? CreditScore { get; set; }
        public virtual Currency? Currency { get; set; }
    }
}
