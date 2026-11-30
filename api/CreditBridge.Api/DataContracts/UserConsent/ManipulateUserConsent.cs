using System.ComponentModel.DataAnnotations;
using creditbridgebackend.Enums;

namespace creditbridgebackend.DataContracts.UserConsent
{
    public class ManipulateUserConsent
    {
        public int Id { get; set; }

        [Required]
        public int LenderId { get; set; }

        public ConsentType ConsentType { get; set; }
        public DateTime ExpiresAt { get; set; }
    }
}
