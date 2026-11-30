using creditbridgebackend.Classes;
using creditbridgebackend.DataContracts.MockProvider;
using creditbridgebackend.Models;
using creditbridgebackend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace creditbridgebackend.Controllers
{
    /// <summary>
    /// Simulates the real-time data integration layer that would connect to
    /// EcoCash / CABS / OneMoney provider APIs in production.
    ///
    /// All endpoints are marked [Authorize] to prevent accidental data pollution,
    /// but no special permission beyond Transactions.Create is required for demo use.
    ///
    /// Supported providers: EcoCash, OneMoney, Telecash, CABS
    /// </summary>
    [ApiController]
    [Route("mock-provider")]
    public class MockProviderController : ControllerBase
    {
        private readonly dbContext db;
        private readonly IMockProviderService mockProvider;

        private static readonly HashSet<string> ValidProviders =
            new(StringComparer.OrdinalIgnoreCase) { "EcoCash", "OneMoney", "Telecash", "CABS" };

        public MockProviderController(dbContext _db, IMockProviderService _mockProvider)
        {
            db = _db;
            mockProvider = _mockProvider;
        }

        [HttpGet("poll")]
        [Authorize(Policy = "Transactions.View")]
        public async Task<ActionResult<MockProviderPollResponse>> Poll([FromQuery] string provider = "EcoCash", [FromQuery] DateTime? from = null, [FromQuery] DateTime? to = null, [FromQuery] int count = 20)
        {
            if (!ValidProviders.Contains(provider))
                return BadRequest(new { message = $"Unknown provider '{provider}'. Valid: EcoCash, OneMoney, Telecash, CABS" });

            var rangeFrom = from ?? DateTime.UtcNow.AddDays(-7);
            var rangeTo = to ?? DateTime.UtcNow;

            var result = await mockProvider.PollTransactionsAsync(provider, rangeFrom, rangeTo, count);
            return result;
        }

        [HttpPost("webhook/generate")]
        [Authorize(Policy = "Transactions.View")]
        public ActionResult<MockProviderWebhookPayload> GenerateWebhook([FromQuery] string provider = "EcoCash")
        {
            if (!ValidProviders.Contains(provider))
                return BadRequest(new { message = $"Unknown provider '{provider}'." });

            var payload = mockProvider.GenerateWebhookEvent(provider);
            return Ok(payload);
        }

        [HttpPost("reconcile/{userId}")]
        [Authorize(Policy = "Transactions.View")]
        public async Task<ActionResult<ReconciliationResultDto>> Reconcile(int userId, [FromQuery] string provider = "EcoCash", [FromQuery] DateTime? from = null, [FromQuery] DateTime? to = null)
        {
            if (!ValidProviders.Contains(provider))
                return BadRequest(new { message = $"Unknown provider '{provider}'." });
                
            var loggedInUser = await User.GetCurrentUserAsync(db);
            if (loggedInUser == null) return Unauthorized();
            if (!AccessControl.IsSelfOrAdmin(loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

            var rangeFrom = from ?? DateTime.UtcNow.AddDays(-30);
            var rangeTo = to ?? DateTime.UtcNow;

            var result = await mockProvider.ReconcileAsync(userId, provider, rangeFrom, rangeTo);
            return Ok(result);
        }

        [HttpPost("ingest/{userId}")]
        [Authorize(Policy = "Transactions.Create")]
        public async Task<ActionResult<IngestResultDto>> Ingest(int userId, [FromQuery] string provider = "EcoCash", [FromQuery] DateTime? from = null, [FromQuery] DateTime? to = null)
        {
            if (!ValidProviders.Contains(provider))
                return BadRequest(new { message = $"Unknown provider '{provider}'." });

            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!AccessControl.IsSelfOrAdmin(loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var rangeFrom = from ?? DateTime.UtcNow.AddDays(-30);
                var rangeTo = to ?? DateTime.UtcNow;

                return await mockProvider.IngestMockTransactionsAsync(userId, provider, rangeFrom, rangeTo, loggedInUser.Id);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"Ingest failed: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }
    }
}
