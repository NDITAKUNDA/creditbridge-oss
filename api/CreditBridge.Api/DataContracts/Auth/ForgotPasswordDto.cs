using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.DataContracts.Auth
{
    public class ForgotPasswordDto
    {
        [Required]
        [EmailAddress]
        public required string Email { get; set; }
    }
}
