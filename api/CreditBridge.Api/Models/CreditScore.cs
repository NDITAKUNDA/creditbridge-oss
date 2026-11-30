using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;

namespace creditbridgebackend.Models
{
    public class CreditScore
    {
        [Key]
        public int Id { get; set; }
        public int UserId { get; set; }
        public int Score { get; set; }
        public DateTime CalculatedAt { get; set; }
        public DateTime ExpiresAt { get; set; }
        public int Version { get; set; }
        public bool IsActive { get; set; } = true;
        public bool IsDeleted { get; set; } = false;
        public int UpdatedBy { get; set; }
        public DateTime CreatedDate { get; set; } = DateTime.Now;
        public DateTime UpdatedAt { get; set; } = DateTime.Now;

        public virtual User? User { get; set; }

        [JsonIgnore]
        public virtual ICollection<CreditScoreFactor> CreditScoreFactors { get; set; } = new List<CreditScoreFactor>();
    }
}
