using Microsoft.AspNetCore.RateLimiting;
using creditbridgebackend.Classes;
using creditbridgebackend.DataContracts.Auth;
using creditbridgebackend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.IdentityModel.Tokens;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("auth")]
    public class AuthController : ControllerBase
    {
        private readonly dbContext db;
        private readonly IMemoryCache _cache;
        private readonly IWebHostEnvironment _env;

        public AuthController(dbContext db, IMemoryCache cache, IWebHostEnvironment env)
        {
            this.db = db;
            _cache = cache;
            _env = env;
        }

        [HttpPost("login")]
        [EnableRateLimiting(RateLimitPolicies.Auth)]
        public async Task<ActionResult<UserSessionInfoDto>> Login([FromBody] LoginDto request)
        {
            var user = await db.Users
                .Include(u => u.Role)
                .FirstOrDefaultAsync(u => (u.UserName == request.UserName || u.Email == request.UserName || u.Phone == request.UserName) && !u.IsDeleted);

            if (user == null || !Encryption.VerifyPassword(request.Password, user.Password))
                return Unauthorized(new { message = "Invalid username or password" });

            // Check if user is locked
            if (user.IsLocked) return Unauthorized(new { message = "Account is locked. Contact administrator." });

            // Check if user is active
            if (!user.IsActive) return Unauthorized(new { message = "Account is inactive. Contact administrator." });

            var role = user.Role;
            if (role == null) return NotFound(new { message = "User role not found" });

            // Login User
            int tokenExpiration = Int32.Parse(Config.Value("Jwt:TokenValidity"));
            var expiry = request.RememberMe ? DateTime.Now.AddDays(tokenExpiration) : DateTime.Now.AddHours(tokenExpiration);

            // Generate JWT token
            var secretKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(Config.Value("JWT:Secret")));
            var signinCredentials = new SigningCredentials(secretKey, SecurityAlgorithms.HmacSha256);
            var tokenOptions = new JwtSecurityToken(
                issuer: Config.Value("JWT:ValidIssuer"),
                audience: Config.Value("JWT:ValidAudience"),
                claims: GetClaims(user, role),
                expires: expiry,
                signingCredentials: signinCredentials
            );
            var tokenString = new JwtSecurityTokenHandler().WriteToken(tokenOptions);

            user.LastLogin = DateTime.Now;

            db.Users.Update(user);
            await db.SaveChangesAsync();

            return new UserSessionInfoDto
            {
                Id = user.Id,
                FullName = user.FirstName + " " + user.LastName,
                UserName = user.UserName,
                Phone = user.Phone,
                Permissions = string.Join(",", Permissions.GetAllPermissions()),
                Token = tokenString
            };
        }

        [HttpGet("current-user")]
        [Authorize]
        public async Task<ActionResult<UserSessionInfoDto>> LoggedUser()
        {
            try
            {
                var userName = User.FindFirstValue(ClaimTypes.NameIdentifier);
                var user = await db.Users
                    .AsNoTracking()
                    .FirstOrDefaultAsync(x => x.UserName == userName);

                if (user == null) return NotFound();

                return new UserSessionInfoDto
                {
                    Id = user.Id,
                    FullName = user.FirstName + " " + user.LastName,
                    UserName = user.UserName,
                    Phone = user.Phone,
                    Permissions = string.Join(",", Permissions.GetAllPermissions()),
                    Token = "" // not returned for security purposes
                };
            }
            catch (Exception ex)
            {
                Console.WriteLine(ex + "While trying to get logged in user.");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("logout")]
        [Authorize]
        public IActionResult LogOut()
        {
            var token = HttpContext.Request.Headers["Authorization"].ToString().Replace("Bearer ", "");
            if (string.IsNullOrEmpty(token)) return Ok();

            var handler = new JwtSecurityTokenHandler();
            if (handler.ReadToken(token) is JwtSecurityToken jwt)
            {
                var expiry = jwt.ValidTo;
                var ttl = expiry - DateTime.UtcNow;
                if (ttl > TimeSpan.Zero)
                {
                    _cache.Set($"revoked:{token}", true, ttl);
                }
            }

            return Ok(new { message = "Logged out successfully" });
        }

        [HttpPost("forgot-password")]
        [EnableRateLimiting(RateLimitPolicies.Auth)]
        public async Task<ActionResult> ForgotPassword([FromBody] ForgotPasswordDto dto)
        {
            try
            {
                var user = await db.Users
                    .FirstOrDefaultAsync(u => u.Email == dto.Email && !u.IsDeleted);

                // Always return OK to prevent email enumeration
                if (user == null)
                    return Ok(new { message = "If an account with that email exists, a password reset has been initiated." });

                // Generate a time-limited reset token and store in cache
                var resetToken = Guid.NewGuid().ToString("N");
                _cache.Set($"reset:{resetToken}", user.Id, TimeSpan.FromMinutes(30));

                // No email service exists yet. Returning the token in the response would let anyone who
                // knows an email address reset that account, so it is only exposed in Development
                // (for local testing). Elsewhere it is logged to the server console for the operator.
                if (_env.IsDevelopment())
                {
                    return Ok(new
                    {
                        message = "If an account with that email exists, a password reset has been initiated.",
                        resetToken
                    });
                }

                Console.WriteLine($"[password-reset] Token issued for user {user.Id}; deliver it out of band (no email service configured).");
                return Ok(new { message = "If an account with that email exists, a password reset has been initiated." });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred during forgot password: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("reset-password")]
        [EnableRateLimiting(RateLimitPolicies.Auth)]
        public async Task<ActionResult> ResetPassword([FromBody] ResetPasswordDto dto)
        {
            try
            {
                if (!_cache.TryGetValue($"reset:{dto.Token}", out int userId))
                    return BadRequest(new { message = "Invalid or expired reset token." });

                var user = await db.Users.FirstOrDefaultAsync(u => u.Id == userId && !u.IsDeleted);
                if (user == null) return BadRequest(new { message = "Invalid or expired reset token." });

                user.Password = Encryption.HashPassword(dto.NewPassword);
                user.UpdatedAt = DateTime.Now;
                await db.SaveChangesAsync();

                // Remove the used token
                _cache.Remove($"reset:{dto.Token}");

                return Ok(new { message = "Password has been reset successfully." });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred during password reset: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("change-password")]
        [Authorize]
        public async Task<ActionResult> ChangePassword([FromBody] ChangePasswordDto dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var user = await db.Users.FirstOrDefaultAsync(u => u.Id == loggedInUser.Id);
                if (user == null) return Unauthorized();

                if (!Encryption.VerifyPassword(dto.CurrentPassword, user.Password))
                    return BadRequest(new { message = "Current password is incorrect." });

                user.Password = Encryption.HashPassword(dto.NewPassword);
                user.UpdatedAt = DateTime.Now;
                await db.SaveChangesAsync();

                return Ok(new { message = "Password changed successfully." });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred during password change: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        private static List<Claim> GetClaims(User user, Role role)
        {
            var claims = new List<Claim>
            {
                new Claim(ClaimTypes.Sid, user.Id.ToString()),
                new Claim(ClaimTypes.NameIdentifier, user.UserName),
                new Claim(ClaimTypes.Name, user.FirstName),
                new Claim(ClaimTypes.Role, role.Title)
            };

            if (role.Permissions.Equals("all", StringComparison.OrdinalIgnoreCase))
            {
                foreach (var permission in Permissions.GetAllPermissions())
                {
                    claims.Add(new Claim("permission", permission));
                }
            }
            else
            {
                var permissions = role.Permissions
                    .Split(',', StringSplitOptions.RemoveEmptyEntries);

                foreach (var permission in permissions)
                {
                    claims.Add(new Claim("permission", permission.Trim()));
                }
            }

            return claims;
        }
    }
}
