using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;

namespace creditbridgebackend.Models
{
    public class Lender
    {
        [Key]
        public int Id { get; set; }
        public required string Name { get; set; }
        public required string RegistrationNumber { get; set; }
        public required string ContactEmail { get; set; }
        public string? ContactPhone { get; set; }
        public string? Address { get; set; }
        public bool IsVerified { get; set; } = false;
        public bool IsActive { get; set; } = true;
        public bool IsDeleted { get; set; } = false;
        public int UpdatedBy { get; set; }
        public DateTime CreatedDate { get; set; } = DateTime.Now;
        public DateTime UpdatedAt { get; set; } = DateTime.Now;

        [JsonIgnore]
        public virtual ICollection<CreditApplication> CreditApplications { get; set; } = new List<CreditApplication>();

        [JsonIgnore]
        public virtual ICollection<UserConsent> UserConsents { get; set; } = new List<UserConsent>();

        [JsonIgnore]
        public virtual ICollection<LenderUser> LenderUsers { get; set; } = new List<LenderUser>();
    }
}
