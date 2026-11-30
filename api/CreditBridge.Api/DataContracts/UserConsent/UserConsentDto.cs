using creditbridgebackend.DataContracts.Lender;
using creditbridgebackend.DataContracts.User;

namespace creditbridgebackend.DataContracts.UserConsent
{
    public class UserConsentDto
    {
        public int Id { get; set; }
        public int UserId { get; set; }
        public int LenderId { get; set; }
        public required string ConsentType { get; set; }
        public DateTime GrantedAt { get; set; }
        public DateTime ExpiresAt { get; set; }
        public DateTime? RevokedAt { get; set; }
        public bool IsActive { get; set; }

        public UserDto? User { get; set; }
        public LenderDto? Lender { get; set; }

        public static UserConsentDto FromEntity(Models.UserConsent consent)
        {
            return new UserConsentDto
            {
                Id = consent.Id,
                UserId = consent.UserId,
                LenderId = consent.LenderId,
                ConsentType = consent.ConsentType.ToString(),
                GrantedAt = consent.GrantedAt,
                ExpiresAt = consent.ExpiresAt,
                RevokedAt = consent.RevokedAt,
                IsActive = consent.IsActive,
                User = consent.User != null ? UserDto.FromEntity(consent.User) : null,
                Lender = consent.Lender != null ? LenderDto.FromEntity(consent.Lender) : null
            };
        }
    }
}
