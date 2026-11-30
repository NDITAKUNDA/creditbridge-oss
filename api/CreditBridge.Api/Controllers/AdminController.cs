using creditbridgebackend.DataContracts.Admin;
using creditbridgebackend.Enums;
using creditbridgebackend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("admin")]
    public class AdminController : ControllerBase
    {
        private readonly dbContext db;

        public AdminController(dbContext db)
        {
            this.db = db;
        }

        [HttpGet("dashboard")]
        [Authorize(Policy = "AuditLogs.View")]
        public async Task<ActionResult<DashboardDto>> GetDashboard()
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var totalUsers = await db.Users.CountAsync(u => !u.IsDeleted);
                var activeUsers = await db.Users.CountAsync(u => !u.IsDeleted && u.IsActive);
                var totalScoresGenerated = await db.CreditScores.CountAsync(s => !s.IsDeleted);
                var activeLenders = await db.Lenders.CountAsync(l => !l.IsDeleted && l.IsActive);
                var totalApplications = await db.CreditApplications.CountAsync(a => !a.IsDeleted);
                var pendingApplications = await db.CreditApplications.CountAsync(a => !a.IsDeleted && a.Status == CreditApplicationStatus.Pending);
                var approvedApplications = await db.CreditApplications.CountAsync(a => !a.IsDeleted && a.Status == CreditApplicationStatus.Approved);
                var rejectedApplications = await db.CreditApplications.CountAsync(a => !a.IsDeleted && a.Status == CreditApplicationStatus.Rejected);
                var activeConsents = await db.UserConsents.CountAsync(c => c.IsActive && c.ExpiresAt > DateTime.Now && c.RevokedAt == null);
                var averageCreditScore = await db.CreditScores
                    .Where(s => s.IsActive && !s.IsDeleted)
                    .Select(s => (double?)s.Score)
                    .AverageAsync() ?? 0;

                return new DashboardDto
                {
                    TotalUsers = totalUsers,
                    ActiveUsers = activeUsers,
                    TotalScoresGenerated = totalScoresGenerated,
                    ActiveLenders = activeLenders,
                    TotalApplications = totalApplications,
                    PendingApplications = pendingApplications,
                    ApprovedApplications = approvedApplications,
                    RejectedApplications = rejectedApplications,
                    ActiveConsents = activeConsents,
                    AverageCreditScore = Math.Round(averageCreditScore, 1)
                };
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching dashboard data: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }
    }
}
