using creditbridgebackend.Enums;
using creditbridgebackend.Models;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Classes
{
    /// <summary>
    /// Record-level access rules. Permission policies (e.g. "CreditScores.View") only say what *kind* of
    /// data a role may see; these checks decide *whose* data:
    ///  - administrators may see everyone's data;
    ///  - borrowers may see only their own;
    ///  - lender staff may see a borrower's credit data only while that borrower has an active,
    ///    unexpired, unrevoked consent to a lender the staff member works for.
    /// </summary>
    public static class AccessControl
    {
        // Seeded role ids (see Models/dbContext.cs).
        public const int SuperAdminRoleId = 1;
        public const int AdminRoleId = 2;

        public static bool IsAdmin(User user) =>
            user.RoleId == SuperAdminRoleId || user.RoleId == AdminRoleId;

        public static bool IsSelfOrAdmin(User user, int targetUserId) =>
            IsAdmin(user) || user.Id == targetUserId;

        public static Task<bool> ActsForLenderAsync(dbContext db, User user, int lenderId) =>
            db.LenderUsers.AsNoTracking()
                .AnyAsync(lu => lu.LenderId == lenderId && lu.UserId == user.Id && lu.IsActive);

        /// <summary>Admin, the borrower themself, or staff of a lender holding active consent.</summary>
        public static async Task<bool> CanViewCreditDataAsync(dbContext db, User user, int targetUserId)
        {
            if (IsSelfOrAdmin(user, targetUserId)) return true;

            var now = DateTime.Now;
            var callerLenderIds = db.LenderUsers.AsNoTracking()
                .Where(lu => lu.UserId == user.Id && lu.IsActive)
                .Select(lu => lu.LenderId);

            return await db.UserConsents.AsNoTracking().AnyAsync(c =>
                c.UserId == targetUserId &&
                callerLenderIds.Contains(c.LenderId) &&
                (c.ConsentType == ConsentType.CreditScoreAccess || c.ConsentType == ConsentType.FullProfileAccess) &&
                c.IsActive &&
                c.RevokedAt == null &&
                c.ExpiresAt > now);
        }

        public const string ForbiddenMessage = "You do not have access to this user's data.";
    }
}
