using creditbridgebackend.Enums;
using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.Models
{
    public class Provider
    {
        [Key]
        public int Id { get; set; }
        public required string Name { get; set; }
        public FinancialAccountType Type { get; set; }
        public required string Country { get; set; }
        public string? SmsPattern { get; set; }
        public string? TransactionCodePattern { get; set; }
        public string? Icon { get; set; }
        public required string Color { get; set; }
        public bool IsActive { get; set; } = true;
        public bool IsDeleted { get; set; } = false;
        public int UpdatedBy { get; set; }

        public DateTime CreatedDate { get; set; } = DateTime.Now;
        public DateTime UpdatedAt { get; set; } = DateTime.Now;
    }
}
