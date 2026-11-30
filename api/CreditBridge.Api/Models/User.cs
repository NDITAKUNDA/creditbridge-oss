using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;

namespace creditbridgebackend.Models
{
    public class User
    {
        [Key]
        public int Id { get; set; }
        public int RoleId { get; set; }
        public required string FirstName { get; set; }
        public required string LastName { get; set; }
        public required string UserName { get; set; }
        public string? Email { get; set; }
        public required string Password { get; set; }
        public required string Phone { get; set; }
        public DateTime? DateofBirth { get; set; }
        public string? Province { get; set; }
        public string? District { get; set; }
        public int OccupationCategory { get; set; } = 0;
        public int PrimaryMobilePlatform { get; set; }
        public int YearsUsing { get; set; } = 1;
        public string? ProfileImagePath { get; set; }
        public string? IdDocumentPath { get; set; }
        public int KycStatus { get; set; } = (int)Enums.KycStatus.Pending;
        public DateTime LastLogin { get; set; } = DateTime.Now;
        public bool IsActive { get; set; } = true;
        public bool IsLocked { get; set; } = false;
        public bool IsDeleted { get; set; } = false;
        public int UpdatedBy { get; set; } = 0;
        public DateTime CreatedDate { get; set; } = DateTime.Now;
        public DateTime UpdatedAt { get; set; } = DateTime.Now;

        public virtual Role? Role { get; set; }

        [JsonIgnore]
        public virtual ICollection<Transaction> Transactions { get; set; } = new List<Transaction>();

        [JsonIgnore]
        public virtual ICollection<CreditScore> CreditScores { get; set; } = new List<CreditScore>();

        [JsonIgnore]
        public virtual ICollection<CreditApplication> CreditApplications { get; set; } = new List<CreditApplication>();

        [JsonIgnore]
        public virtual ICollection<UserConsent> UserConsents { get; set; } = new List<UserConsent>();

        [JsonIgnore]
        public virtual ICollection<AuditLog> AuditLogs { get; set; } = new List<AuditLog>();

        [JsonIgnore]
        public virtual ICollection<Notification> Notifications { get; set; } = new List<Notification>();

        [JsonIgnore]
        public virtual ICollection<LenderUser> LenderUsers { get; set; } = new List<LenderUser>();
    }
}
