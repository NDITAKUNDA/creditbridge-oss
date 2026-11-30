using creditbridgebackend.Enums;
using creditbridgebackend.Models;

namespace creditbridgebackend.Services
{
    public interface IConsentManagementService
    {
        Task<UserConsent> GrantConsentAsync(int userId, int lenderId, ConsentType type, DateTime expiresAt);
        Task<bool> RevokeConsentAsync(int consentId, int userId);
        Task<List<UserConsent>> GetUserConsentsAsync(int userId);
        Task<bool> HasActiveConsentAsync(int userId, int lenderId, ConsentType type);
    }
}
