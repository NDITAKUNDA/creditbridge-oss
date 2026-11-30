using creditbridgebackend.Enums;
using creditbridgebackend.Models;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Services
{
    public class ConsentManagementService : IConsentManagementService
    {
        private readonly dbContext _db;

        public ConsentManagementService(dbContext db)
        {
            _db = db;
        }

        public async Task<UserConsent> GrantConsentAsync(int userId, int lenderId, ConsentType type, DateTime expiresAt)
        {
            // Check for existing active consent of the same type
            var existing = await _db.UserConsents
                .FirstOrDefaultAsync(c =>
                    c.UserId == userId &&
                    c.LenderId == lenderId &&
                    c.ConsentType == type &&
                    c.IsActive &&
                    c.RevokedAt == null &&
                    c.ExpiresAt > DateTime.Now);

            if (existing != null)
                return existing;

            var consent = new UserConsent
            {
                UserId = userId,
                LenderId = lenderId,
                ConsentType = type,
                ExpiresAt = expiresAt,
                IsActive = true
            };

            _db.UserConsents.Add(consent);
            await _db.SaveChangesAsync();

            return consent;
        }

        public async Task<bool> RevokeConsentAsync(int consentId, int userId)
        {
            var consent = await _db.UserConsents
                .FirstOrDefaultAsync(c => c.Id == consentId && c.UserId == userId && c.IsActive);

            if (consent == null)
                return false;

            consent.RevokedAt = DateTime.Now;
            consent.IsActive = false;

            await _db.SaveChangesAsync();
            return true;
        }

        public async Task<List<UserConsent>> GetUserConsentsAsync(int userId)
        {
            return await _db.UserConsents
                .Include(c => c.Lender)
                .AsNoTracking()
                .Where(c => c.UserId == userId)
                .OrderByDescending(c => c.GrantedAt)
                .ToListAsync();
        }

        public async Task<bool> HasActiveConsentAsync(int userId, int lenderId, ConsentType type)
        {
            return await _db.UserConsents
                .AsNoTracking()
                .AnyAsync(c =>
                    c.UserId == userId &&
                    c.LenderId == lenderId &&
                    c.ConsentType == type &&
                    c.IsActive &&
                    c.ExpiresAt > DateTime.Now &&
                    c.RevokedAt == null);
        }
    }
}
