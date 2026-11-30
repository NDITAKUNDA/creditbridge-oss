using creditbridgebackend.Classes;
using creditbridgebackend.DataContracts.UserConsent;
using creditbridgebackend.Models;
using creditbridgebackend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("consent")]
    public class ConsentController : ControllerBase
    {
        private readonly dbContext db;
        private readonly IConsentManagementService _consentService;

        public ConsentController(dbContext db, IConsentManagementService consentService)
        {
            this.db = db;
            _consentService = consentService;
        }

        [HttpPost("grant")]
        [Authorize(Policy = "Consent.Create")]
        public async Task<ActionResult<UserConsentDto>> Grant([FromBody] ManipulateUserConsent dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var consent = await _consentService.GrantConsentAsync(loggedInUser.Id, dto.LenderId, dto.ConsentType, dto.ExpiresAt);
                return UserConsentDto.FromEntity(consent);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while granting consent: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("my-consents")]
        [Authorize(Policy = "Consent.View")]
        public async Task<ActionResult<List<UserConsentDto>>> GetMyConsents()
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var consents = await _consentService.GetUserConsentsAsync(loggedInUser.Id);
                return consents.Select(UserConsentDto.FromEntity).ToList();
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching consents: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{userId}")]
        [Authorize(Policy = "Consent.View")]
        public async Task<ActionResult<List<UserConsentDto>>> GetUserConsents(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!AccessControl.IsSelfOrAdmin(loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var consents = await _consentService.GetUserConsentsAsync(userId);
                return consents.Select(UserConsentDto.FromEntity).ToList();
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching user consents: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpDelete("{consentId}")]
        [Authorize(Policy = "Consent.Delete")]
        public async Task<ActionResult> Revoke(int consentId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var result = await _consentService.RevokeConsentAsync(consentId, loggedInUser.Id);
                if (!result) return NotFound(new { message = "Consent not found or you do not have permission to revoke it." });

                return Ok(new { message = "Consent revoked successfully." });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while revoking consent: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }
    }
}
