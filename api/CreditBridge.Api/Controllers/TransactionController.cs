using creditbridgebackend.Classes;
using creditbridgebackend.DataContracts;
using creditbridgebackend.DataContracts.Transaction;
using creditbridgebackend.DataContracts.User;
using creditbridgebackend.Enums;
using creditbridgebackend.Models;
using creditbridgebackend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("transactions")]
    public class TransactionController : ControllerBase
    {
        private readonly dbContext db;
        private readonly ITransactionAnalysisService _transactionAnalysis;

        public TransactionController(dbContext db, ITransactionAnalysisService transactionAnalysis)
        {
            this.db = db;
            _transactionAnalysis = transactionAnalysis;
        }

        [HttpGet("get-all")]
        [Authorize(Policy = "Transactions.View")]
        public async Task<ActionResult<Paged<TransactionDto>>> GetAll(int page = 1, int pageSize = 10, string? searchValue = null, string sortDirection = "asc")
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                page = Math.Max(page, 1);
                pageSize = 600; // Math.Clamp(pageSize, 10, 250);

                IQueryable<Transaction> query = db.Transactions
                    .Include(t => t.User)
                    .Include(t => t.Currency)
                    .Include(t => t.Provider)
                    .Where(t => !t.IsDeleted)
                    .AsNoTracking();

                if (loggedInUser.RoleId > 1)
                {
                    query = query.Where(t => t.UserId == loggedInUser.Id);
                }

                if (!string.IsNullOrWhiteSpace(searchValue))
                {
                    searchValue = searchValue.Trim();

                    if (int.TryParse(searchValue, out int id))
                    {
                        query = query.Where(t => t.Id == id);
                    }
                }

                var totalRecords = await query.CountAsync();

                var transactions = await query
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .ToListAsync();

                var list = transactions.Select(TransactionDto.FromEntity).ToList();

                var result = new Paged<TransactionDto>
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
                Console.Error.WriteLine($"An error occurred while fetching transactions: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("get-detail/{id}")]
        [Authorize(Policy = "Transactions.View")]
        public async Task<ActionResult<TransactionDto>> GetDetail(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var transaction = await db.Transactions
                    .Include(t => t.User)
                    .Include(t => t.Currency)
                    .Include(t => t.Provider)
                    .AsNoTracking()
                    .FirstOrDefaultAsync(t => t.Id == id && !t.IsDeleted);

                if (transaction == null) return NotFound();
                if (!AccessControl.IsSelfOrAdmin(loggedInUser, transaction.UserId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                return TransactionDto.FromEntity(transaction);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching transaction details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("create")]
        [Authorize(Policy = "Transactions.Create")]
        public async Task<ActionResult<TransactionDto>> Create([FromBody] ManipulateTransaction dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var provider = await db.Providers
                    .AsNoTracking()
                    .FirstOrDefaultAsync(p => p.Id == dto.ProviderId);
                if (provider == null) return BadRequest(new { message = "Invalid provider." });

                var currency = await db.Currencies
                    .AsNoTracking()
                    .FirstOrDefaultAsync(c => c.Id == dto.CurrencyId);
                if (currency == null) return BadRequest(new { message = "Invalid currency." });

                var conflict = await db.Transactions
                    .AsNoTracking()
                    .Where(t => t.ExternalTransactionId == dto.ExternalTransactionId)
                    .Select(t => new { ExternalTransactionIdConflict = t.ExternalTransactionId == dto.ExternalTransactionId })
                    .FirstOrDefaultAsync();

                if (conflict != null)
                {
                    return Conflict(new
                    {
                        message = "Validation failed",
                        errors = new { externalTransactionId = conflict.ExternalTransactionIdConflict ? "External transaction ID already exists." : null }
                    });
                }


                var newTransaction = new Transaction
                {
                    UserId = loggedInUser.Id,
                    ProviderId = dto.ProviderId,
                    Amount = dto.Amount,
                    CurrencyId = dto.CurrencyId,
                    Date = dto.Date,
                    ReceiverName = dto.ReceiverName,
                    ReceiverPhone = dto.ReceiverPhone,
                    ReferenceNumber = dto.ReferenceNumber,
                    AccountNumber = dto.AccountNumber,
                    Balance = dto.Balance,
                    Type = dto.Type,
                    Category = dto.Category,
                    MerchantCategoryCode = dto.MerchantCategoryCode,
                    Direction = dto.Direction,
                    IsRecurring = dto.IsRecurring,
                    Latitude = dto.Latitude,
                    Longitude = dto.Longitude,
                    ExternalTransactionId = dto.ExternalTransactionId,
                    MerchantName = dto.MerchantName,
                    RawMessage = dto.RawMessage
                };

                db.Transactions.Add(newTransaction);
                await db.SaveChangesAsync();

                return TransactionDto.FromEntity(newTransaction);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while creating transaction, details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPut("update")]
        [Authorize(Policy = "Transactions.Edit")]
        public async Task<ActionResult<TransactionDto>> Update([FromBody] ManipulateTransaction dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var transaction = await db.Transactions.FirstOrDefaultAsync(t => t.Id == dto.Id && t.UserId == loggedInUser.Id && !t.IsDeleted);
                if (transaction == null) return NotFound();

                var provider = await db.Providers
                    .AsNoTracking()
                    .FirstOrDefaultAsync(p => p.Id == dto.ProviderId);
                if (provider == null) return BadRequest(new { message = "Invalid provider." });

                var currency = await db.Currencies
                    .AsNoTracking()
                    .FirstOrDefaultAsync(c => c.Id == dto.CurrencyId);
                if (currency == null) return BadRequest(new { message = "Invalid currency." });

                if (!string.IsNullOrEmpty(dto.ExternalTransactionId))
                {
                    var conflict = await db.Transactions
                        .AsNoTracking()
                        .AnyAsync(t => t.ExternalTransactionId == dto.ExternalTransactionId && t.Id != dto.Id);
                    if (conflict) return Conflict(new { message = "External transaction ID already exists." });
                }

                transaction.ProviderId = dto.ProviderId;
                transaction.Amount = dto.Amount;
                transaction.CurrencyId = dto.CurrencyId;
                transaction.Date = dto.Date;
                transaction.ReceiverName = dto.ReceiverName;
                transaction.ReceiverPhone = dto.ReceiverPhone;
                transaction.ReferenceNumber = dto.ReferenceNumber;
                transaction.AccountNumber = dto.AccountNumber;
                transaction.Balance = dto.Balance;
                transaction.Type = dto.Type;
                transaction.Category = dto.Category;
                transaction.MerchantCategoryCode = dto.MerchantCategoryCode;
                transaction.Direction = dto.Direction;
                transaction.IsRecurring = dto.IsRecurring;
                transaction.Latitude = dto.Latitude;
                transaction.Longitude = dto.Longitude;
                transaction.ExternalTransactionId = dto.ExternalTransactionId;
                transaction.MerchantName = dto.MerchantName;
                transaction.RawMessage = dto.RawMessage;
                transaction.UpdatedAt = DateTime.Now;

                await db.SaveChangesAsync();

                return TransactionDto.FromEntity(transaction);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while updating transaction {dto.Id} details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpDelete("delete/{id}")]
        [Authorize(Policy = "Transactions.Delete")]
        public async Task<ActionResult> Delete(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var transaction = await db.Transactions
                    .FirstOrDefaultAsync(t => t.Id == id && t.UserId == loggedInUser.Id);
                if (transaction == null) return NotFound();

                transaction.IsDeleted = true;
                transaction.UpdatedAt = DateTime.Now;

                await db.SaveChangesAsync();
                return Ok();
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while deleting transaction {id}: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("bulk-import")]
        [Authorize(Policy = "Transactions.Create")]
        public async Task<ActionResult> BulkImport([FromBody] List<ManipulateTransaction> dtos)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                if (dtos == null || dtos.Count == 0)
                    return BadRequest(new { message = "No transactions provided." });

                if (dtos.Count > 500)
                    return BadRequest(new { message = "Maximum 500 transactions per import." });

                var providerIds = dtos.Select(d => d.ProviderId).Distinct().ToList();
                var validProviderIds = await db.Providers
                    .AsNoTracking()
                    .Where(p => providerIds.Contains(p.Id) && !p.IsDeleted)
                    .Select(p => p.Id)
                    .ToListAsync();

                var invalidProviders = providerIds.Except(validProviderIds).ToList();
                if (invalidProviders.Any())
                    return BadRequest(new { message = $"Invalid provider IDs: {string.Join(", ", invalidProviders)}" });

                var currencyIds = dtos.Select(d => d.CurrencyId).Distinct().ToList();
                var validCurrencyIds = await db.Currencies
                    .AsNoTracking()
                    .Where(c => currencyIds.Contains(c.Id) && !c.IsDeleted)
                    .Select(c => c.Id)
                    .ToListAsync();

                var invalidCurrencies = currencyIds.Except(validCurrencyIds).ToList();
                if (invalidCurrencies.Any())
                    return BadRequest(new { message = $"Invalid currency IDs: {string.Join(", ", invalidCurrencies)}" });

                var externalIds = dtos
                    .Where(d => !string.IsNullOrEmpty(d.ExternalTransactionId))
                    .Select(d => d.ExternalTransactionId)
                    .ToList();

                if (externalIds.Count != externalIds.Distinct().Count())
                    return BadRequest(new { message = "Duplicate external transaction IDs in batch." });

                if (externalIds.Any())
                {
                    var existingExternalIds = await db.Transactions
                        .AsNoTracking()
                        .Where(t => externalIds.Contains(t.ExternalTransactionId))
                        .Select(t => t.ExternalTransactionId)
                        .ToListAsync();

                    if (existingExternalIds.Any())
                        return Conflict(new { message = $"External transaction IDs already exist: {string.Join(", ", existingExternalIds)}" });
                }

                var transactions = dtos.Select(dto => new Transaction
                {
                    UserId = loggedInUser.Id,
                    ProviderId = dto.ProviderId,
                    Amount = dto.Amount,
                    CurrencyId = dto.CurrencyId,
                    Date = dto.Date,
                    ReceiverName = dto.ReceiverName,
                    ReceiverPhone = dto.ReceiverPhone,
                    ReferenceNumber = dto.ReferenceNumber,
                    AccountNumber = dto.AccountNumber,
                    Balance = dto.Balance,
                    Type = dto.Type,
                    Category = dto.Category,
                    MerchantCategoryCode = dto.MerchantCategoryCode,
                    Direction = dto.Direction,
                    IsRecurring = dto.IsRecurring,
                    Latitude = dto.Latitude,
                    Longitude = dto.Longitude,
                    ExternalTransactionId = dto.ExternalTransactionId,
                    MerchantName = dto.MerchantName,
                    RawMessage = dto.RawMessage
                }).ToList();

                db.Transactions.AddRange(transactions);
                await db.SaveChangesAsync();

                return Ok(new { Imported = transactions.Count });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while bulk importing transactions: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("categorized")]
        [Authorize(Policy = "Transactions.View")]
        public async Task<ActionResult<Paged<TransactionDto>>> GetCategorized(int page = 1, int pageSize = 10, string? searchValue = null)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                page = Math.Max(page, 1);
                pageSize = Math.Clamp(pageSize, 10, 250);

                IQueryable<Transaction> query = db.Transactions
                    .Include(t => t.User)
                    .Include(t => t.Currency)
                    .Include(t => t.Provider)
                    .Where(t => !t.IsDeleted)
                    .AsNoTracking();

                if (!string.IsNullOrWhiteSpace(searchValue))
                {
                    searchValue = searchValue.Trim();
                    if (int.TryParse(searchValue, out int id))
                    {
                        query = query.Where(t => t.Id == id);
                    }
                }

                var totalRecords = await query.CountAsync();

                var transactions = await query
                    .OrderByDescending(t => t.Date)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .ToListAsync();

                var list = transactions.Select(t =>
                {
                    var dto = TransactionDto.FromEntity(t);
                    dto.Category = _transactionAnalysis.CategorizeTransaction(t).ToString();
                    return dto;
                }).ToList();

                return new Paged<TransactionDto>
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
                Console.Error.WriteLine($"An error occurred while fetching categorized transactions: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("statistics/{userId}")]
        [Authorize(Policy = "Transactions.View")]
        public async Task<ActionResult<TransactionStatisticsDto>> GetStatistics(int userId, int months = 6)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!AccessControl.IsSelfOrAdmin(loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                months = Math.Clamp(months, 1, 24);
                var since = DateTime.Now.AddMonths(-months);

                var transactions = await db.Transactions
                    .Where(t => t.UserId == userId && !t.IsDeleted && t.Date >= since)
                    .AsNoTracking()
                    .ToListAsync();

                var totalIncome = transactions
                    .Where(t => t.Direction == TransactionDirection.In)
                    .Sum(t => t.Amount);

                var totalExpenses = transactions
                    .Where(t => t.Direction == TransactionDirection.Out)
                    .Sum(t => t.Amount);

                var monthlyTrend = transactions
                    .GroupBy(t => t.Date.ToString("yyyy-MM"))
                    .OrderBy(g => g.Key)
                    .Select(g => new MonthlySummary
                    {
                        Month = g.Key,
                        Income = g.Where(t => t.Direction == TransactionDirection.In).Sum(t => t.Amount),
                        Expenses = g.Where(t => t.Direction == TransactionDirection.Out).Sum(t => t.Amount),
                        TransactionCount = g.Count()
                    })
                    .ToList();

                var categoryBreakdown = transactions
                    .GroupBy(t => t.Category.ToString())
                    .Select(g => new CategoryBreakdown
                    {
                        Category = g.Key,
                        TotalAmount = g.Sum(t => t.Amount),
                        Count = g.Count(),
                        Percentage = transactions.Count > 0
                            ? Math.Round((decimal)g.Count() / transactions.Count * 100, 2)
                            : 0
                    })
                    .OrderByDescending(c => c.TotalAmount)
                    .ToList();

                return new TransactionStatisticsDto
                {
                    TotalIncome = totalIncome,
                    TotalExpenses = totalExpenses,
                    NetFlow = totalIncome - totalExpenses,
                    TotalTransactions = transactions.Count,
                    AvgTransactionAmount = transactions.Count > 0
                        ? Math.Round(transactions.Average(t => t.Amount), 2)
                        : 0,
                    MonthlyTrend = monthlyTrend,
                    CategoryBreakdown = categoryBreakdown
                };
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching transaction statistics: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }
    }
}
