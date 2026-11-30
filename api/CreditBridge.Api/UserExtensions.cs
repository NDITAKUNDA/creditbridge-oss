using creditbridgebackend.Models;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;

namespace creditbridgebackend
{
    public static class UserExtensions
    {
        public static async Task<User> GetCurrentUserAsync(this ClaimsPrincipal user, dbContext db)
        {
            var username = user.FindFirst(ClaimTypes.NameIdentifier)?.Value;

            if (string.IsNullOrWhiteSpace(username))
                throw new UnauthorizedAccessException("User is not authenticated");

            var currentUser = await db.Users
                .AsNoTracking()
                .FirstOrDefaultAsync(u => u.UserName == username);

            if (currentUser == null)
                throw new UnauthorizedAccessException("User not found");

            return currentUser;
        }
    }
}
