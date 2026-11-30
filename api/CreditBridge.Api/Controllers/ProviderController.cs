using creditbridgebackend.DataContracts;
using creditbridgebackend.DataContracts.Currency;
using creditbridgebackend.DataContracts.Provider;
using creditbridgebackend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("providers")]
    public class ProviderController : ControllerBase
    {
        private readonly dbContext db;

        public ProviderController(dbContext db)
        {
            this.db = db;
        }

        [HttpGet("get-all")]
        [Authorize(Policy = "Providers.View")]
        public async Task<ActionResult<Paged<ProviderDto>>> GetAll(int page = 1, int pageSize = 10, string? searchValue = null, string sortDirection = "asc")
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                page = Math.Max(page, 1);
                pageSize = Math.Clamp(pageSize, 10, 250);

                IQueryable<Provider> query = db.Providers
                    .AsNoTracking()
                    .Where(p => !p.IsDeleted);

                if (!string.IsNullOrWhiteSpace(searchValue))
                {
                    searchValue = searchValue.Trim();

                    if (int.TryParse(searchValue, out int id))
                    {
                        query = query.Where(p => p.Id == id);
                    }
                }

                var totalRecords = await query.CountAsync();

                var providers = await query
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .ToListAsync();

                var list = providers.Select(ProviderDto.FromEntity).ToList();

                var result = new Paged<ProviderDto>
                {
                    Page = page,
                    PageSize = pageSize,
                    TotalRecords = totalRecords,
                    TotalPages = (int)Math.Ceiling(totalRecords / (double)pageSize),
                    Data = list
                };

                return result;
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching providers: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("get-detail/{id}")]
        [Authorize(Policy = "Providers.View")]
        public async Task<ActionResult<ProviderDto>> GetDetail(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var provider = await db.Providers
                    .AsNoTracking()
                    .FirstOrDefaultAsync(p => p.Id == id && !p.IsDeleted);

                if (provider == null) return NotFound();

                return ProviderDto.FromEntity(provider);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching provider {id} details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("create")]
        [Authorize(Policy = "Providers.Create")]
        public async Task<ActionResult<ProviderDto>> Create([FromBody] ManipulateProvider dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var conflict = await db.Providers
                    .AsNoTracking()
                    .FirstOrDefaultAsync(p => p.Name.ToLower() == dto.Name.ToLower() && !p.IsDeleted);
                if (conflict != null) return Conflict();

                var newProvider = new Provider
                {
                    Name = dto.Name,
                    Type = dto.Type,
                    Country = dto.Country,
                    SmsPattern = dto.SmsPattern,
                    TransactionCodePattern = dto.TransactionCodePattern,
                    Icon = dto.Icon,
                    Color = dto.Color,
                    IsActive = dto.IsActive,
                    UpdatedBy = loggedInUser.Id,
                };

                db.Providers.Add(newProvider);
                await db.SaveChangesAsync();

                return ProviderDto.FromEntity(newProvider);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while creating provider, details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPut("update")]
        [Authorize(Policy = "Providers.Edit")]
        public async Task<ActionResult<ProviderDto>> Update([FromBody] ManipulateProvider dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var provider = await db.Providers.FirstOrDefaultAsync(c => c.Id == dto.Id && !c.IsDeleted);
                if (provider == null) return NotFound();

                provider.SmsPattern = dto.SmsPattern;
                provider.TransactionCodePattern = dto.TransactionCodePattern;
                provider.Color = dto.Color;
                provider.Icon = dto.Icon;
                provider.IsActive = dto.IsActive;
                provider.UpdatedBy = loggedInUser.Id;
                provider.UpdatedAt = DateTime.Now;

                await db.SaveChangesAsync();

                return ProviderDto.FromEntity(provider);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while updating provider {dto.Id} details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpDelete("delete/{id}")]
        [Authorize(Policy = "Providers.Delete")]
        public async Task<ActionResult> Delete(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var provider = await db.Providers
                    .FirstOrDefaultAsync(t => t.Id == id);
                if (provider == null) return NotFound();

                provider.IsDeleted = true;
                provider.UpdatedBy = loggedInUser.Id;
                provider.UpdatedAt = DateTime.Now;

                await db.SaveChangesAsync();
                return Ok();
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while deleting currency {id}: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }
    }
}
