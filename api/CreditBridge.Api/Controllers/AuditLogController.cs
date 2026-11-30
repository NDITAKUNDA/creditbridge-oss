using creditbridgebackend.DataContracts;
using creditbridgebackend.DataContracts.AuditLog;
using creditbridgebackend.Enums;
using creditbridgebackend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("admin/audit-log")]
    public class AuditLogController : ControllerBase
    {
        private readonly dbContext db;

        public AuditLogController(dbContext db)
        {
            this.db = db;
        }

        [HttpGet]
        [Authorize(Policy = "AuditLogs.View")]
        public async Task<ActionResult<Paged<AuditLogDto>>> GetAll(
            int page = 1,
            int pageSize = 10,
            AuditAction? action = null,
            string? entityType = null,
            int? userId = null,
            DateTime? from = null,
            DateTime? to = null)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                page = Math.Max(page, 1);
                pageSize = Math.Clamp(pageSize, 10, 250);

                IQueryable<Models.AuditLog> query = db.AuditLogs
                    .Include(a => a.User)
                    .AsNoTracking();

                if (action.HasValue)
                    query = query.Where(a => a.Action == action.Value);

                if (!string.IsNullOrWhiteSpace(entityType))
                    query = query.Where(a => a.EntityType == entityType.Trim());

                if (userId.HasValue)
                    query = query.Where(a => a.UserId == userId.Value);

                if (from.HasValue)
                    query = query.Where(a => a.Timestamp >= from.Value);

                if (to.HasValue)
                    query = query.Where(a => a.Timestamp <= to.Value);

                var totalRecords = await query.CountAsync();

                var logs = await query
                    .OrderByDescending(a => a.Timestamp)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .ToListAsync();

                var list = logs.Select(AuditLogDto.FromEntity).ToList();

                return new Paged<AuditLogDto>
                {
                    Page = page,
                    PageSize = pageSize,
                    TotalRecords = totalRecords,
                    TotalPages = (int)Math.Ceiling(totalRecords / (double)pageSize),
                    Data = list
                };
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching audit logs: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }
    }
}
