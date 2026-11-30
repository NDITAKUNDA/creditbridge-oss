using creditbridgebackend.DataContracts;
using creditbridgebackend.DataContracts.Notification;
using creditbridgebackend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("notifications")]
    [Authorize]
    public class NotificationController : ControllerBase
    {
        private readonly dbContext db;

        public NotificationController(dbContext db)
        {
            this.db = db;
        }

        [HttpGet]
        public async Task<ActionResult<Paged<NotificationDto>>> GetAll(int page = 1, int pageSize = 10, bool? unreadOnly = null)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                page = Math.Max(page, 1);
                pageSize = Math.Clamp(pageSize, 10, 250);

                IQueryable<Notification> query = db.Notifications
                    .Where(n => n.UserId == loggedInUser.Id)
                    .AsNoTracking();

                if (unreadOnly == true)
                {
                    query = query.Where(n => !n.IsRead);
                }

                var totalRecords = await query.CountAsync();

                var notifications = await query
                    .OrderByDescending(n => n.CreatedDate)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .ToListAsync();

                var list = notifications.Select(NotificationDto.FromEntity).ToList();

                return new Paged<NotificationDto>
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
                Console.Error.WriteLine($"An error occurred while fetching notifications: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("unread-count")]
        public async Task<ActionResult> GetUnreadCount()
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var count = await db.Notifications
                    .CountAsync(n => n.UserId == loggedInUser.Id && !n.IsRead);

                return Ok(new { UnreadCount = count });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching unread count: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPut("{id}/read")]
        public async Task<ActionResult> MarkAsRead(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var notification = await db.Notifications
                    .FirstOrDefaultAsync(n => n.Id == id && n.UserId == loggedInUser.Id);

                if (notification == null) return NotFound();

                notification.IsRead = true;
                notification.ReadAt = DateTime.Now;
                await db.SaveChangesAsync();

                return Ok(NotificationDto.FromEntity(notification));
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while marking notification as read: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPut("read-all")]
        public async Task<ActionResult> MarkAllAsRead()
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var unreadNotifications = await db.Notifications
                    .Where(n => n.UserId == loggedInUser.Id && !n.IsRead)
                    .ToListAsync();

                foreach (var n in unreadNotifications)
                {
                    n.IsRead = true;
                    n.ReadAt = DateTime.Now;
                }

                await db.SaveChangesAsync();

                return Ok(new { MarkedAsRead = unreadNotifications.Count });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while marking all notifications as read: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpDelete("{id}")]
        public async Task<ActionResult> Delete(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var notification = await db.Notifications
                    .FirstOrDefaultAsync(n => n.Id == id && n.UserId == loggedInUser.Id);

                if (notification == null) return NotFound();

                db.Notifications.Remove(notification);
                await db.SaveChangesAsync();

                return Ok();
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while deleting notification: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }
    }
}
