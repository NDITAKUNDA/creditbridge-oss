using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.DataContracts.Auth
{
    public class LoginDto
    {
        [Required]
        public required string UserName { get; set; } // Can also be phone numbers for users

        [Required]
        public required string Password { get; set; }
        public bool RememberMe { get; set; }
    }
}
