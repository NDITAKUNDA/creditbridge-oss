using creditbridgebackend.DataContracts;
using creditbridgebackend.DataContracts.Currency;
using creditbridgebackend.DataContracts.Transaction;
using creditbridgebackend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("currencies")]
    public class CurrencyController : ControllerBase
    {
        private readonly dbContext db;

        public CurrencyController(dbContext db)
        {
            this.db = db;
        }

        [HttpGet("get-all")]
        [Authorize(Policy = "Currencies.View")]
        public async Task<ActionResult<Paged<CurrencyDto>>> GetAll(int page = 1, int pageSize = 10, string? searchValue = null, string sortDirection = "asc")
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                page = Math.Max(page, 1);
                pageSize = Math.Clamp(pageSize, 10, 250);

                IQueryable<Currency> query = db.Currencies
                    .AsNoTracking()
                    .Where(c => c.IsActive);

                if (!string.IsNullOrWhiteSpace(searchValue))
                {
                    searchValue = searchValue.Trim();

                    if (int.TryParse(searchValue, out int id))
                    {
                        query = query.Where(c => c.Id == id);
                    }
                }

                var totalRecords = await query.CountAsync();

                var currencies = await query
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .ToListAsync();

                var list = currencies.Select(CurrencyDto.FromEntity).ToList();

                var result = new Paged<CurrencyDto>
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
                Console.Error.WriteLine($"An error occurred while fetching currencies: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("get-detail/{id}")]
        [Authorize(Policy = "Currencies.View")]
        public async Task<ActionResult<CurrencyDto>> GetDetail(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var currency = await db.Currencies
                    .AsNoTracking()
                    .FirstOrDefaultAsync(c => c.Id == id && !c.IsDeleted);

                if (currency == null) return NotFound();

                return CurrencyDto.FromEntity(currency);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching currency {id} details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("create")]
        [Authorize(Policy = "Currencies.Create")]
        public async Task<ActionResult<CurrencyDto>> Create([FromBody] ManipulateCurrency dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var conflict = await db.Currencies
                    .AsNoTracking()
                    .FirstOrDefaultAsync(c => c.Name.ToLower() == dto.Name.ToLower() || c.Code.ToLower() == dto.Code.ToLower());
                if (conflict != null) return Conflict();

                var newCurrency = new Currency
                {
                    Name = dto.Name,
                    Code = dto.Code,
                    UpdatedBy = loggedInUser.Id,
                };

                db.Currencies.Add(newCurrency);
                await db.SaveChangesAsync();

                return CurrencyDto.FromEntity(newCurrency);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while creating currency, details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPut("update")]
        [Authorize(Policy = "Currencies.Edit")]
        public async Task<ActionResult<CurrencyDto>> Update([FromBody] ManipulateCurrency dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var currency = await db.Currencies.FirstOrDefaultAsync(c => c.Id == dto.Id && !c.IsDeleted);
                if (currency == null) return NotFound();

                currency.IsActive = dto.IsActive;
                currency.UpdatedBy = loggedInUser.Id;
                currency.UpdatedAt = DateTime.Now;

                await db.SaveChangesAsync();

                return CurrencyDto.FromEntity(currency);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while updating currency {dto.Id} details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpDelete("delete/{id}")]
        [Authorize(Policy = "Currencies.Delete")]
        public async Task<ActionResult> Delete(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var currency = await db.Currencies
                    .FirstOrDefaultAsync(t => t.Id == id);
                if (currency == null) return NotFound();

                currency.IsDeleted = true;
                currency.UpdatedBy = loggedInUser.Id;
                currency.UpdatedAt = DateTime.Now;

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
