using creditbridgebackend.Classes;
using creditbridgebackend.DataContracts;
using creditbridgebackend.DataContracts.AuditLog;
using creditbridgebackend.DataContracts.CreditScore;
using creditbridgebackend.DataContracts.Lender;
using creditbridgebackend.Enums;
using creditbridgebackend.Models;
using creditbridgebackend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("lenders")]
    public class LenderController : ControllerBase
    {
        private readonly dbContext db;
        private readonly IConsentManagementService _consentService;
        private readonly ICreditScoringService _scoringService;

        public LenderController(dbContext db, IConsentManagementService consentService, ICreditScoringService scoringService)
        {
            this.db = db;
            _consentService = consentService;
            _scoringService = scoringService;
        }

        [HttpGet("get-all")]
        [Authorize(Policy = "Lenders.View")]
        public async Task<ActionResult<Paged<LenderDto>>> GetAll(int page = 1, int pageSize = 10, string? searchValue = null)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                page = Math.Max(page, 1);
                pageSize = Math.Clamp(pageSize, 10, 250);

                IQueryable<Lender> query = db.Lenders
                    .Where(l => !l.IsDeleted)
                    .AsNoTracking();

                if (!string.IsNullOrWhiteSpace(searchValue))
                {
                    searchValue = searchValue.Trim();
                    query = query.Where(l =>
                        l.Name.Contains(searchValue) ||
                        l.RegistrationNumber.Contains(searchValue) ||
                        l.ContactEmail.Contains(searchValue));
                }

                var totalRecords = await query.CountAsync();

                var lenders = await query
                    .OrderByDescending(l => l.CreatedDate)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .ToListAsync();

                var list = lenders.Select(LenderDto.FromEntity).ToList();

                return new Paged<LenderDto>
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
                Console.Error.WriteLine($"An error occurred while fetching lenders: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("get-detail/{id}")]
        [Authorize(Policy = "Lenders.View")]
        public async Task<ActionResult<LenderDto>> GetDetail(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var lender = await db.Lenders
                    .AsNoTracking()
                    .FirstOrDefaultAsync(l => l.Id == id && !l.IsDeleted);

                if (lender == null) return NotFound();

                return LenderDto.FromEntity(lender);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching lender details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("create")]
        [Authorize(Policy = "Lenders.Create")]
        public async Task<ActionResult<LenderDto>> Create([FromBody] ManipulateLender dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var conflict = await db.Lenders
                    .AsNoTracking()
                    .AnyAsync(l => l.RegistrationNumber == dto.RegistrationNumber && !l.IsDeleted);

                if (conflict)
                {
                    return Conflict(new { message = "A lender with this registration number already exists." });
                }

                var lender = new Lender
                {
                    Name = dto.Name,
                    RegistrationNumber = dto.RegistrationNumber,
                    ContactEmail = dto.ContactEmail,
                    ContactPhone = dto.ContactPhone,
                    Address = dto.Address,
                    IsVerified = dto.IsVerified,
                    IsActive = dto.IsActive,
                    UpdatedBy = loggedInUser.Id
                };

                db.Lenders.Add(lender);
                await db.SaveChangesAsync();

                return LenderDto.FromEntity(lender);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while creating lender: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPut("update")]
        [Authorize(Policy = "Lenders.Edit")]
        public async Task<ActionResult<LenderDto>> Update([FromBody] ManipulateLender dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var lender = await db.Lenders.FirstOrDefaultAsync(l => l.Id == dto.Id && !l.IsDeleted);
                if (lender == null) return NotFound();

                var conflict = await db.Lenders
                    .AsNoTracking()
                    .AnyAsync(l => l.RegistrationNumber == dto.RegistrationNumber && l.Id != dto.Id && !l.IsDeleted);

                if (conflict)
                {
                    return Conflict(new { message = "A lender with this registration number already exists." });
                }

                lender.Name = dto.Name;
                lender.RegistrationNumber = dto.RegistrationNumber;
                lender.ContactEmail = dto.ContactEmail;
                lender.ContactPhone = dto.ContactPhone;
                lender.Address = dto.Address;
                lender.IsVerified = dto.IsVerified;
                lender.IsActive = dto.IsActive;
                lender.UpdatedBy = loggedInUser.Id;
                lender.UpdatedAt = DateTime.Now;

                await db.SaveChangesAsync();

                return LenderDto.FromEntity(lender);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while updating lender: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpDelete("delete/{id}")]
        [Authorize(Policy = "Lenders.Delete")]
        public async Task<ActionResult> Delete(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var lender = await db.Lenders.FirstOrDefaultAsync(l => l.Id == id && !l.IsDeleted);
                if (lender == null) return NotFound();

                lender.IsDeleted = true;
                lender.UpdatedBy = loggedInUser.Id;
                lender.UpdatedAt = DateTime.Now;

                await db.SaveChangesAsync();
                return Ok();
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while deleting lender {id}: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{id}/credit-inquiries")]
        [Authorize(Policy = "Lenders.View")]
        public async Task<ActionResult<Paged<AuditLogDto>>> GetCreditInquiries(int id, int page = 1, int pageSize = 10)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!AccessControl.IsAdmin(loggedInUser) && !await AccessControl.ActsForLenderAsync(db, loggedInUser, id)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var lender = await db.Lenders.AsNoTracking().FirstOrDefaultAsync(l => l.Id == id && !l.IsDeleted);
                if (lender == null) return NotFound();

                page = Math.Max(page, 1);
                pageSize = Math.Clamp(pageSize, 10, 250);

                IQueryable<Models.AuditLog> query = db.AuditLogs
                    .Include(a => a.User)
                    .Where(a => a.Action == AuditAction.CreditInquiry &&
                                a.EntityType == "CreditScore" &&
                                a.Details != null && a.Details.Contains($"LenderId:{id}"))
                    .AsNoTracking();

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
                Console.Error.WriteLine($"An error occurred while fetching credit inquiries: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("inquire/{userId}")]
        [Authorize(Policy = "CreditScores.View")]
        public async Task<ActionResult<CreditScoreDto>> InquireCreditScore(int userId, [FromQuery] int lenderId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var lender = await db.Lenders.AsNoTracking().FirstOrDefaultAsync(l => l.Id == lenderId && !l.IsDeleted && l.IsActive);
                if (lender == null) return BadRequest(new { message = "Invalid or inactive lender." });

                // The caller must act for this lender (or be an administrator). Otherwise a user of one
                // lender, or a borrower, could pass another lender's id and use that lender's consents.
                if (!AccessControl.IsAdmin(loggedInUser) && !await AccessControl.ActsForLenderAsync(db, loggedInUser, lenderId))
                {
                    return StatusCode(StatusCodes.Status403Forbidden, new { message = "You are not authorised to make inquiries for this lender." });
                }

                var hasConsent = await _consentService.HasActiveConsentAsync(userId, lenderId, ConsentType.CreditScoreAccess);
                if (!hasConsent)
                {
                    return StatusCode(StatusCodes.Status403Forbidden, new { message = "User has not granted credit score access consent to this lender." });
                }

                var score = await _scoringService.GetCurrentScoreAsync(userId);
                if (score == null) return NotFound(new { message = "No active credit score found for this user." });

                db.AuditLogs.Add(new Models.AuditLog
                {
                    UserId = loggedInUser.Id,
                    Action = AuditAction.CreditInquiry,
                    EntityType = "CreditScore",
                    EntityId = score.Id,
                    Details = $"LenderId:{lenderId} inquired credit score for UserId:{userId}",
                    IpAddress = HttpContext.Connection.RemoteIpAddress?.ToString()
                });
                await db.SaveChangesAsync();

                return CreditScoreDto.FromEntity(score);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while inquiring credit score: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{id}/users")]
        [Authorize(Policy = "Lenders.View")]
        public async Task<ActionResult<Paged<LenderUserDto>>> GetLenderUsers(int id, int page = 1, int pageSize = 10)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!AccessControl.IsAdmin(loggedInUser) && !await AccessControl.ActsForLenderAsync(db, loggedInUser, id)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var lender = await db.Lenders.AsNoTracking().FirstOrDefaultAsync(l => l.Id == id && !l.IsDeleted);
                if (lender == null) return NotFound();

                page = Math.Max(page, 1);
                pageSize = Math.Clamp(pageSize, 10, 250);

                IQueryable<Models.LenderUser> query = db.LenderUsers
                    .Include(lu => lu.User)
                    .ThenInclude(u => u.Role)
                    .Where(lu => lu.LenderId == id && lu.IsActive)
                    .AsNoTracking();

                var totalRecords = await query.CountAsync();

                var lenderUsers = await query
                    .OrderByDescending(lu => lu.AssignedAt)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .ToListAsync();

                var list = lenderUsers.Select(LenderUserDto.FromEntity).ToList();

                return new Paged<LenderUserDto>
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
                Console.Error.WriteLine($"An error occurred while fetching lender users: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("{id}/users/{userId}")]
        [Authorize(Policy = "Lenders.Edit")]
        public async Task<ActionResult<LenderUserDto>> AssignUser(int id, int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var lender = await db.Lenders.AsNoTracking().FirstOrDefaultAsync(l => l.Id == id && !l.IsDeleted);
                if (lender == null) return NotFound(new { message = "Lender not found." });

                var user = await db.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId && !u.IsDeleted);
                if (user == null) return NotFound(new { message = "User not found." });

                var existing = await db.LenderUsers
                    .FirstOrDefaultAsync(lu => lu.LenderId == id && lu.UserId == userId);

                if (existing != null)
                {
                    if (existing.IsActive)
                        return Conflict(new { message = "User is already assigned to this lender." });

                    existing.IsActive = true;
                    existing.AssignedAt = DateTime.Now;
                    await db.SaveChangesAsync();
                    return LenderUserDto.FromEntity(existing);
                }

                var lenderUser = new Models.LenderUser
                {
                    LenderId = id,
                    UserId = userId
                };

                db.LenderUsers.Add(lenderUser);
                await db.SaveChangesAsync();

                return LenderUserDto.FromEntity(lenderUser);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while assigning user to lender: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpDelete("{id}/users/{userId}")]
        [Authorize(Policy = "Lenders.Edit")]
        public async Task<ActionResult> RemoveUser(int id, int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var lenderUser = await db.LenderUsers
                    .FirstOrDefaultAsync(lu => lu.LenderId == id && lu.UserId == userId && lu.IsActive);

                if (lenderUser == null) return NotFound();

                lenderUser.IsActive = false;
                await db.SaveChangesAsync();

                return Ok();
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while removing user from lender: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }
    }
}
