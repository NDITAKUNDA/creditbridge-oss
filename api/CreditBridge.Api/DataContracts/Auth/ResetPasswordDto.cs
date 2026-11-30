using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.DataContracts.Auth
{
    public class ResetPasswordDto
    {
        [Required]
        public required string Token { get; set; }

        [Required]
        [MinLength(6)]
        public required string NewPassword { get; set; }
    }
}
