using creditbridgebackend.Classes;
using creditbridgebackend.DataContracts;
using creditbridgebackend.DataContracts.CreditApplication;
using creditbridgebackend.Enums;
using creditbridgebackend.Models;
using creditbridgebackend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("credit-applications")]
    public class CreditApplicationController : ControllerBase
    {
        private readonly dbContext db;
        private readonly ICreditScoringService _scoringService;

        public CreditApplicationController(dbContext db, ICreditScoringService scoringService)
        {
            this.db = db;
            _scoringService = scoringService;
        }

        [HttpPost("create")]
        [Authorize(Policy = "CreditApplications.Create")]
        public async Task<ActionResult<CreditApplicationDto>> Create([FromBody] ManipulateCreditApplication dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var lender = await db.Lenders.AsNoTracking()
                    .FirstOrDefaultAsync(l => l.Id == dto.LenderId && !l.IsDeleted && l.IsActive);
                if (lender == null) return BadRequest(new { message = "Invalid or inactive lender." });

                var currency = await db.Currencies.AsNoTracking()
                    .FirstOrDefaultAsync(c => c.Id == dto.CurrencyId && !c.IsDeleted);
                if (currency == null) return BadRequest(new { message = "Invalid currency." });

                var currentScore = await _scoringService.GetCurrentScoreAsync(loggedInUser.Id);

                var application = new CreditApplication
                {
                    UserId = loggedInUser.Id,
                    LenderId = dto.LenderId,
                    CreditScoreId = currentScore?.Id,
                    RequestedAmount = dto.RequestedAmount,
                    CurrencyId = dto.CurrencyId,
                    Status = CreditApplicationStatus.Pending,
                    UpdatedBy = loggedInUser.Id
                };

                db.CreditApplications.Add(application);
                await db.SaveChangesAsync();

                var created = await db.CreditApplications
                    .Include(a => a.User)
                    .Include(a => a.Lender)
                    .Include(a => a.CreditScore)
                    .Include(a => a.Currency)
                    .AsNoTracking()
                    .FirstOrDefaultAsync(a => a.Id == application.Id);

                return CreditApplicationDto.FromEntity(created!);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while creating credit application: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("get-all")]
        [Authorize(Policy = "CreditApplications.View")]
        public async Task<ActionResult<Paged<CreditApplicationDto>>> GetAll(int page = 1, int pageSize = 10, string? searchValue = null)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                page = Math.Max(page, 1);
                pageSize = Math.Clamp(pageSize, 10, 250);

                IQueryable<CreditApplication> query = db.CreditApplications
                    .Include(a => a.User)
                    .Include(a => a.Lender)
                    .Include(a => a.CreditScore)
                    .Include(a => a.Currency)
                    .Where(a => !a.IsDeleted)
                    .AsNoTracking();

                // Non-admins only see their own applications, or applications made to a lender they work for.
                if (!AccessControl.IsAdmin(loggedInUser))
                {
                    var callerLenderIds = db.LenderUsers.Where(lu => lu.UserId == loggedInUser.Id && lu.IsActive).Select(lu => lu.LenderId);
                    query = query.Where(a => a.UserId == loggedInUser.Id || callerLenderIds.Contains(a.LenderId));
                }

                if (!string.IsNullOrWhiteSpace(searchValue))
                {
                    searchValue = searchValue.Trim();
                    if (int.TryParse(searchValue, out int id))
                    {
                        query = query.Where(a => a.Id == id);
                    }
                }

                var totalRecords = await query.CountAsync();

                var applications = await query
                    .OrderByDescending(a => a.CreatedDate)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .ToListAsync();

                var list = applications.Select(CreditApplicationDto.FromEntity).ToList();

                return new Paged<CreditApplicationDto>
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
                Console.Error.WriteLine($"An error occurred while fetching credit applications: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("get-detail/{id}")]
        [Authorize(Policy = "CreditApplications.View")]
        public async Task<ActionResult<CreditApplicationDto>> GetDetail(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var application = await db.CreditApplications
                    .Include(a => a.User)
                    .Include(a => a.Lender)
                    .Include(a => a.CreditScore)
                    .Include(a => a.Currency)
                    .AsNoTracking()
                    .FirstOrDefaultAsync(a => a.Id == id && !a.IsDeleted);

                if (application == null) return NotFound();
                if (!AccessControl.IsSelfOrAdmin(loggedInUser, application.UserId) && !await AccessControl.ActsForLenderAsync(db, loggedInUser, application.LenderId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                return CreditApplicationDto.FromEntity(application);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching credit application details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("user/{userId}")]
        [Authorize(Policy = "CreditApplications.View")]
        public async Task<ActionResult<Paged<CreditApplicationDto>>> GetByUser(int userId, int page = 1, int pageSize = 10)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!AccessControl.IsSelfOrAdmin(loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                page = Math.Max(page, 1);
                pageSize = Math.Clamp(pageSize, 10, 250);

                IQueryable<CreditApplication> query = db.CreditApplications
                    .Include(a => a.User)
                    .Include(a => a.Lender)
                    .Include(a => a.CreditScore)
                    .Include(a => a.Currency)
                    .Where(a => a.UserId == userId && !a.IsDeleted)
                    .AsNoTracking();

                var totalRecords = await query.CountAsync();

                var applications = await query
                    .OrderByDescending(a => a.CreatedDate)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .ToListAsync();

                var list = applications.Select(CreditApplicationDto.FromEntity).ToList();

                return new Paged<CreditApplicationDto>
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
                Console.Error.WriteLine($"An error occurred while fetching user credit applications: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPut("{id}/status")]
        [Authorize(Policy = "CreditApplications.Edit")]
        public async Task<ActionResult<CreditApplicationDto>> UpdateStatus(int id, [FromBody] UpdateCreditApplicationStatus dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var application = await db.CreditApplications
                    .Include(a => a.User)
                    .Include(a => a.Lender)
                    .Include(a => a.CreditScore)
                    .Include(a => a.Currency)
                    .FirstOrDefaultAsync(a => a.Id == id && !a.IsDeleted);

                if (application == null) return NotFound();
                if (!AccessControl.IsAdmin(loggedInUser) && !await AccessControl.ActsForLenderAsync(db, loggedInUser, application.LenderId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                application.Status = dto.Status;
                application.DecisionNotes = dto.DecisionNotes;
                application.DecisionDate = DateTime.Now;
                application.UpdatedBy = loggedInUser.Id;
                application.UpdatedAt = DateTime.Now;

                await db.SaveChangesAsync();

                return CreditApplicationDto.FromEntity(application);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while updating credit application status: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }
    }
}
