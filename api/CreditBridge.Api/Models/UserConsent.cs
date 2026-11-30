using creditbridgebackend.Enums;
using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.Models
{
    public class UserConsent
    {
        [Key]
        public int Id { get; set; }
        public int UserId { get; set; }
        public int LenderId { get; set; }
        public ConsentType ConsentType { get; set; }
        public DateTime GrantedAt { get; set; } = DateTime.Now;
        public DateTime ExpiresAt { get; set; }
        public DateTime? RevokedAt { get; set; }
        public bool IsActive { get; set; } = true;

        public virtual User? User { get; set; }
        public virtual Lender? Lender { get; set; }
    }
}
