using creditbridgebackend.Classes;
using creditbridgebackend.DataContracts.TransactionDuplicate;
using creditbridgebackend.Models;
using creditbridgebackend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("duplicate-detection")]
    public class DuplicateDetectionController : ControllerBase
    {
        private readonly dbContext db;
        private readonly IDuplicateDetectionService detection;

        public DuplicateDetectionController(dbContext _db, IDuplicateDetectionService _detection)
        {
            db = _db;
            detection = _detection;
        }

        [HttpPost("scan/{userId}")]
        [Authorize(Policy = "Transactions.Edit")]
        public async Task<ActionResult<List<TransactionDuplicateDto>>> ScanUser(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var duplicates = await detection.DetectDuplicatesForUserAsync(userId, loggedInUser.Id);
                return duplicates.Select(TransactionDuplicateDto.FromEntity).ToList();
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"Duplicate scan failed: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{userId}")]
        [Authorize(Policy = "Transactions.View")]
        public async Task<ActionResult<List<TransactionDuplicateDto>>> GetForUser(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!AccessControl.IsSelfOrAdmin(loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var duplicates = await detection.GetDuplicatesForUserAsync(userId);
                return duplicates.Select(TransactionDuplicateDto.FromEntity).ToList();
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"Failed to fetch duplicates: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("flag")]
        [Authorize(Policy = "Transactions.Edit")]
        public async Task<ActionResult<TransactionDuplicateDto>> ManualFlag([FromBody] ManualFlagDuplicateDto dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var duplicate = await detection.ManualFlagAsync(dto.OriginalTransactionId, dto.SuspectedDuplicateTransactionId, loggedInUser.Id);
                return TransactionDuplicateDto.FromEntity(duplicate);
            }
            catch (ArgumentException ex)
            {
                return NotFound(new { message = ex.Message });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"Manual flag failed: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPatch("{duplicateId}/review")]
        [Authorize(Policy = "Transactions.Edit")]
        public async Task<ActionResult<TransactionDuplicateDto>> Review(int duplicateId, [FromBody] ReviewDuplicateDto dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var duplicate = await detection.ReviewDuplicateAsync(duplicateId, dto.IsConfirmedDuplicate, loggedInUser.Id);
                return TransactionDuplicateDto.FromEntity(duplicate);
            }
            catch (ArgumentException ex)
            {
                return NotFound(new { message = ex.Message });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"Review failed: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }
    }
}
