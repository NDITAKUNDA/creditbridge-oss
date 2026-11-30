using System.ComponentModel.DataAnnotations;
using creditbridgebackend.Enums;

namespace creditbridgebackend.DataContracts.Provider
{
    public class ManipulateProvider
    {
        public int Id { get; set; }

        [Required]
        public required string Name { get; set; }

        public FinancialAccountType Type { get; set; }

        [Required]
        public required string Country { get; set; }

        public string? SmsPattern { get; set; }
        public string? TransactionCodePattern { get; set; }
        public string? Icon { get; set; }

        [Required]
        public required string Color { get; set; }

        public bool IsActive { get; set; } = true;
    }
}
