using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.DataContracts.Lender
{
    public class ManipulateLender
    {
        public int Id { get; set; }

        [Required]
        public required string Name { get; set; }

        [Required]
        public required string RegistrationNumber { get; set; }

        [Required]
        [EmailAddress]
        public required string ContactEmail { get; set; }

        public string? ContactPhone { get; set; }
        public string? Address { get; set; }
        public bool IsVerified { get; set; } = false;
        public bool IsActive { get; set; } = true;
    }
}
