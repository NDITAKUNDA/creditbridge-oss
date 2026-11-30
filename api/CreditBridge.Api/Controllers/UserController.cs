using Microsoft.AspNetCore.RateLimiting;
using creditbridgebackend.Classes;
using creditbridgebackend.DataContracts;
using creditbridgebackend.DataContracts.User;
using creditbridgebackend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("users")]
    public class UserController : ControllerBase
    {
        private static readonly HashSet<string> AllowedImageTypes = new(StringComparer.OrdinalIgnoreCase) { ".jpg", ".jpeg", ".png", ".webp" };
        private static readonly HashSet<string> AllowedDocumentTypes = new(StringComparer.OrdinalIgnoreCase) { ".jpg", ".jpeg", ".png", ".webp", ".pdf" };
        private const long MaxFileSizeBytes = 5 * 1024 * 1024; // 5 MB

        private readonly dbContext db;

        public UserController(dbContext db)
        {
            this.db = db;
        }

        [HttpGet("me")]
        [Authorize]
        public async Task<ActionResult<UserDto>> GetMyProfile()
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var user = await db.Users
                    .Include(u => u.Role)
                    .AsNoTracking()
                    .FirstOrDefaultAsync(u => u.Id == loggedInUser.Id);

                if (user == null) return NotFound();

                return UserDto.FromEntity(user);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching profile: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("get-all")]
        [Authorize(Policy = "Users.View")]
        public async Task<ActionResult<Paged<UserDto>>> Users(int page = 1, int pageSize = 10, string? searchValue = null, int sortColumn = 0, string sortDirection = "asc")
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                page = Math.Max(page, 1);
                pageSize = Math.Clamp(pageSize, 10, 250);

                IQueryable<User> query = db.Users
                    .Include(u => u.Role)
                    .Where(u => u.RoleId > 1)
                    .AsNoTracking();

                if (!string.IsNullOrWhiteSpace(searchValue))
                {
                    searchValue = searchValue.Trim();

                    if (int.TryParse(searchValue, out int id))
                    {
                        query = query.Where(u => u.Id == id);
                    }
                    else
                    {
                        query = query.Where(u => u.FirstName.Contains(searchValue) || u.LastName.Contains(searchValue) || u.UserName.Contains(searchValue) || u.Email.Contains(searchValue));
                    }
                }

                var totalRecords = await query.CountAsync();

                query = (sortColumn, sortDirection.ToLower()) switch
                {
                    (1, "asc") => query.OrderBy(u => u.FirstName),
                    (1, _) => query.OrderByDescending(u => u.FirstName),
                    (2, "asc") => query.OrderBy(u => u.UserName),
                    (2, _) => query.OrderByDescending(u => u.UserName),
                    (3, "asc") => query.OrderBy(u => u.Email),
                    (3, _) => query.OrderByDescending(u => u.Email),
                    (_, "asc") => query.OrderBy(u => u.Id),
                    _ => query.OrderByDescending(u => u.Id)
                };

                var users = await query
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .ToListAsync();

                var list = users.Select(UserDto.FromEntity).ToList();

                var result = new Paged<UserDto>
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
                Console.Error.WriteLine($"An error occurred while fetching users: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("get-detail/{id}")]
        [Authorize(Policy = "Users.View")]
        public async Task<ActionResult<UserDto>> UserDetail(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var user = await db.Users
                    .Include(u => u.Role)
                    .AsNoTracking()
                    .FirstOrDefaultAsync(u => u.Id == id);

                if (user == null) return NotFound();

                return UserDto.FromEntity(user);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching user details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("create")]
        [Authorize(Policy = "Users.Create")]
        public async Task<ActionResult<UserDto>> CreateUser([FromBody] CreateUserDto dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var conflict = await db.Users
                    .AsNoTracking()
                    .Where(u => u.UserName == dto.UserName || u.Email == dto.Email || u.Phone == dto.Phone)
                    .Select(u => new { UserNameConflict = u.UserName == dto.UserName, EmailConflict = u.Email == dto.Email, PhoneConflict = u.Phone == dto.Phone })
                    .FirstOrDefaultAsync();

                if (conflict != null)
                {
                    return Conflict(new
                    {
                        message = "Validation failed",
                        errors = new
                        {
                            userName = conflict.UserNameConflict ? "Username already exists." : null,
                            email = conflict.EmailConflict ? "Email already exists." : null,
                            phone = conflict.PhoneConflict ? "Phone number already exists.": null
                        }
                    });
                }

                var newUser = new User
                {
                    RoleId = dto.RoleId,
                    FirstName = dto.FirstName,
                    LastName = dto.LastName,
                    UserName = dto.UserName,
                    Email = dto.Email,
                    Phone = dto.Phone,
                    Password = Encryption.HashPassword(dto.Password),
                    DateofBirth = dto.DateofBirth,
                    Province = dto.Province,
                    District = dto.District,
                    OccupationCategory = dto.OccupationCategory,
                    PrimaryMobilePlatform = dto.PrimaryMobilePlatform,
                    YearsUsing = dto.YearsUsing,
                    IsActive = true,
                    IsLocked = false,
                    UpdatedBy = loggedInUser.Id,
                };

                db.Users.Add(newUser);
                await db.SaveChangesAsync();

                return UserDto.FromEntity(newUser);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while creating user details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("signup")]
        [EnableRateLimiting(RateLimitPolicies.Auth)]
        public async Task<ActionResult<UserDto>> SignUp([FromBody] CreateUserDto dto)
        {
            try
            {
                var conflict = await db.Users
                    .AsNoTracking()
                    .Where(u => u.UserName == dto.UserName || u.Email == dto.Email || u.Phone == dto.Phone)
                    .Select(u => new { UserNameConflict = u.UserName == dto.UserName, EmailConflict = u.Email == dto.Email, PhoneConflict = u.Phone == dto.Phone })
                    .FirstOrDefaultAsync();

                if (conflict != null)
                {
                    return Conflict(new
                    {
                        message = "Validation failed",
                        errors = new
                        {
                            userName = conflict.UserNameConflict ? "Username already exists." : null,
                            email = conflict.EmailConflict ? "Email already exists." : null,
                            phone = conflict.PhoneConflict ? "Phone number already exists." : null
                        }
                    });
                }

                var newUser = new User
                {
                    RoleId = dto.RoleId,
                    FirstName = dto.FirstName,
                    LastName = dto.LastName,
                    UserName = dto.UserName,
                    Email = dto.Email,
                    Phone = dto.Phone,
                    Password = Encryption.HashPassword(dto.Password),
                    DateofBirth = dto.DateofBirth,
                    Province = dto.Province,
                    District = dto.District,
                    OccupationCategory = dto.OccupationCategory,
                    PrimaryMobilePlatform = dto.PrimaryMobilePlatform,
                    YearsUsing = dto.YearsUsing,
                    IsActive = true,
                    IsLocked = false,
                    UpdatedBy = 0,
                };

                db.Users.Add(newUser);
                await db.SaveChangesAsync();

                return UserDto.FromEntity(newUser);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while creating user details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPut("update")]
        [Authorize(Policy = "Users.Edit")]
        public async Task<ActionResult<UserDto>> UpdateUser([FromBody] UpdateUserDto dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();


                var user = await db.Users.FirstOrDefaultAsync(u => u.Id == dto.Id);
                if (user == null) return NotFound();

                user.RoleId = dto.RoleId;
                user.FirstName = dto.FirstName;
                user.LastName = dto.LastName;
                user.Phone = dto.Phone;
                user.DateofBirth = dto.DateofBirth;
                user.Province = dto.Province;
                user.District = dto.District;
                user.OccupationCategory = dto.OccupationCategory;
                user.PrimaryMobilePlatform = dto.PrimaryMobilePlatform;
                if (!string.IsNullOrWhiteSpace(dto.Password))
                {
                    user.Password = Encryption.HashPassword(dto.Password);
                }
                user.IsActive = dto.IsActive;
                user.IsLocked = dto.IsLocked;
                user.UpdatedBy = loggedInUser.Id;
                user.UpdatedAt = DateTime.Now;

                db.Users.Update(user);
                await db.SaveChangesAsync();

                return UserDto.FromEntity(user);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while updating user {dto.Id} details: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpDelete("delete/{id}")]
        [Authorize(Policy = "Users.Delete")]
        public async Task<ActionResult> DeleteUser(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var user = await db.Users
                    .FirstOrDefaultAsync(u => u.Id == id);
                if (user == null) return NotFound();

                user.IsLocked = true;
                user.IsDeleted = true;
                user.UpdatedAt = DateTime.Now;

                await db.SaveChangesAsync();
                return Ok();
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while deleting user {id}: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{id}/export-data")]
        [Authorize]
        public async Task<ActionResult> ExportData(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                // Users can only export their own data unless they have Users.View
                var hasPermission = User.Claims.Any(c => c.Type == "permission" && (c.Value == "Users.View" || c.Value == "ALL"));
                if (loggedInUser.Id != id && !hasPermission)
                    return Forbid();

                var user = await db.Users
                    .Include(u => u.Role)
                    .AsNoTracking()
                    .FirstOrDefaultAsync(u => u.Id == id);

                if (user == null) return NotFound();

                var transactions = await db.Transactions
                    .Include(t => t.Currency)
                    .Include(t => t.Provider)
                    .Where(t => t.UserId == id && !t.IsDeleted)
                    .AsNoTracking()
                    .ToListAsync();

                var creditScores = await db.CreditScores
                    .Include(cs => cs.CreditScoreFactors)
                    .Where(cs => cs.UserId == id)
                    .AsNoTracking()
                    .ToListAsync();

                var consents = await db.UserConsents
                    .Where(uc => uc.UserId == id)
                    .AsNoTracking()
                    .ToListAsync();

                var applications = await db.CreditApplications
                    .Where(ca => ca.UserId == id)
                    .AsNoTracking()
                    .ToListAsync();

                var exportData = new
                {
                    ExportDate = DateTime.Now,
                    UserProfile = UserDto.FromEntity(user),
                    Transactions = transactions.Select(DataContracts.Transaction.TransactionDto.FromEntity).ToList(),
                    CreditScores = creditScores.Select(DataContracts.CreditScore.CreditScoreDto.FromEntity).ToList(),
                    Consents = consents.Select(DataContracts.UserConsent.UserConsentDto.FromEntity).ToList(),
                    CreditApplications = applications.Select(DataContracts.CreditApplication.CreditApplicationDto.FromEntity).ToList()
                };

                return Ok(exportData);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while exporting user data: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("{id}/profile-image")]
        [Authorize(Policy = "Users.Edit")]
        public async Task<ActionResult> UploadProfileImage(int id, IFormFile file)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var target = await db.Users.FirstOrDefaultAsync(u => u.Id == id && !u.IsDeleted);
                if (target == null) return NotFound(new { message = "User not found." });

                if (file == null || file.Length == 0)
                    return BadRequest(new { message = "No file provided." });

                if (file.Length > MaxFileSizeBytes)
                    return BadRequest(new { message = "File exceeds the 5 MB limit." });

                var ext = Path.GetExtension(file.FileName);
                if (!AllowedImageTypes.Contains(ext))
                    return BadRequest(new { message = "Only JPEG, PNG, or WebP images are accepted." });

                var uploadDir = Path.Combine(Directory.GetCurrentDirectory(), "uploads", "profiles", id.ToString());
                Directory.CreateDirectory(uploadDir);

                if (!string.IsNullOrWhiteSpace(target.ProfileImagePath))
                {
                    var oldPath = Path.Combine(Directory.GetCurrentDirectory(), target.ProfileImagePath);
                    if (System.IO.File.Exists(oldPath)) System.IO.File.Delete(oldPath);
                }

                var fileName = $"profile_{id}_{DateTime.Now:yyyyMMddHHmmss}{ext}";
                var filePath = Path.Combine(uploadDir, fileName);

                using (var stream = new FileStream(filePath, FileMode.Create))
                    await file.CopyToAsync(stream);

                target.ProfileImagePath = Path.Combine("uploads", "profiles", id.ToString(), fileName).Replace('\\', '/');
                target.UpdatedAt = DateTime.Now;
                target.UpdatedBy = loggedInUser.Id;
                await db.SaveChangesAsync();

                return Ok(new { message = "Profile image uploaded successfully.", path = target.ProfileImagePath });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"Profile image upload failed: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("{id}/id-document")]
        [Authorize(Policy = "Users.Edit")]
        public async Task<ActionResult> UploadIdDocument(int id, IFormFile file)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var target = await db.Users.FirstOrDefaultAsync(u => u.Id == id && !u.IsDeleted);
                if (target == null) return NotFound(new { message = "User not found." });

                if (file == null || file.Length == 0)
                    return BadRequest(new { message = "No file provided." });

                if (file.Length > MaxFileSizeBytes)
                    return BadRequest(new { message = "File exceeds the 5 MB limit." });

                var ext = Path.GetExtension(file.FileName);
                if (!AllowedDocumentTypes.Contains(ext))
                    return BadRequest(new { message = "Only JPEG, PNG, WebP, or PDF documents are accepted." });

                var uploadDir = Path.Combine(Directory.GetCurrentDirectory(), "uploads", "documents", id.ToString());
                Directory.CreateDirectory(uploadDir);

                if (!string.IsNullOrWhiteSpace(target.IdDocumentPath))
                {
                    var oldPath = Path.Combine(Directory.GetCurrentDirectory(), target.IdDocumentPath);
                    if (System.IO.File.Exists(oldPath)) System.IO.File.Delete(oldPath);
                }

                var fileName = $"id_doc_{id}_{DateTime.Now:yyyyMMddHHmmss}{ext}";
                var filePath = Path.Combine(uploadDir, fileName);

                using (var stream = new FileStream(filePath, FileMode.Create))
                    await file.CopyToAsync(stream);

                target.IdDocumentPath = Path.Combine("uploads", "documents", id.ToString(), fileName).Replace('\\', '/');
                target.KycStatus = (int)Enums.KycStatus.Pending;
                target.UpdatedAt = DateTime.Now;
                target.UpdatedBy = loggedInUser.Id;
                await db.SaveChangesAsync();

                return Ok(new
                {
                    message = "ID document uploaded successfully. Your KYC status is now Pending review.",
                    path = target.IdDocumentPath
                });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"ID document upload failed: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{id}/profile-image")]
        [Authorize]
        public async Task<ActionResult> GetProfileImage(int id)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var target = await db.Users
                    .AsNoTracking()
                    .FirstOrDefaultAsync(u => u.Id == id && !u.IsDeleted);
                if (target == null) return NotFound(new { message = "User not found." });

                if (string.IsNullOrWhiteSpace(target.ProfileImagePath))
                    return NotFound(new { message = "No profile image has been uploaded for this user." });

                var fullPath = Path.Combine(Directory.GetCurrentDirectory(), target.ProfileImagePath);
                if (!System.IO.File.Exists(fullPath))
                    return NotFound(new { message = "Image file not found on server." });

                var ext = Path.GetExtension(fullPath).ToLowerInvariant();
                var contentType = ext switch
                {
                    ".jpg" or ".jpeg" => "image/jpeg",
                    ".png" => "image/png",
                    ".webp" => "image/webp",
                    _ => "application/octet-stream"
                };

                var bytes = await System.IO.File.ReadAllBytesAsync(fullPath);
                return File(bytes, contentType);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"Get profile image failed: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPatch("{id}/kyc-status")]
        [Authorize(Policy = "Users.Edit")]
        public async Task<ActionResult> UpdateKycStatus(int id, [FromBody] UpdateKycStatusDto dto)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var target = await db.Users.FirstOrDefaultAsync(u => u.Id == id && !u.IsDeleted);
                if (target == null) return NotFound(new { message = "User not found." });

                if (dto.KycStatus < 0 || dto.KycStatus > 3)
                    return BadRequest(new { message = "Invalid KYC status. Use 0=Unverified, 1=Pending, 2=Verified, 3=Rejected." });

                target.KycStatus = dto.KycStatus;
                target.UpdatedAt = DateTime.Now;
                target.UpdatedBy = loggedInUser.Id;
                await db.SaveChangesAsync();

                var statusLabel = dto.KycStatus switch { 0 => "Unverified", 1 => "Pending", 2 => "Verified", 3 => "Rejected", _ => "Unknown" };
                return Ok(new { message = $"KYC status updated to {statusLabel}." });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"KYC status update failed: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }
    }
}
