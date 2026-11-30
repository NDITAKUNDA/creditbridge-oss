using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.Models
{
    public class CreditScoreFactor
    {
        [Key]
        public int Id { get; set; }
        public int CreditScoreId { get; set; }
        public required string FactorName { get; set; }
        public decimal Weight { get; set; }
        public decimal Value { get; set; }
        public string? Description { get; set; }
        public bool IsDeleted { get; set; } = false;
        public int UpdatedBy { get; set; }
        public DateTime CreatedDate { get; set; } = DateTime.Now;
        public DateTime UpdatedAt { get; set; } = DateTime.Now;

        public virtual CreditScore? CreditScore { get; set; }
    }
}
