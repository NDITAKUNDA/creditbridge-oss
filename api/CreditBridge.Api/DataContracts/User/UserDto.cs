using creditbridgebackend.DataContracts.Auth;

namespace creditbridgebackend.DataContracts.User
{
    public class UserDto
    {
        public int Id { get; set; }
        public int RoleId { get; set; }
        public string FirstName { get; set; } = default!;
        public string LastName { get; set; } = default!;
        public string UserName { get; set; } = default!;
        public string? Email { get; set; }
        public string Phone { get; set; } = default!;
        public DateTime? DateofBirth { get; set; }
        public string? Province { get; set; }
        public string? District { get; set; }
        public int OccupationCategory { get; set; }
        public int PrimaryMobilePlatform { get; set; }
        public int YearsUsing { get; set; } = 1;
        public DateTime LastLogin { get; set; }
        public bool IsActive { get; set; } = true;
        public bool IsLocked { get; set; } = false;
        public DateTime CreatedDate { get; set; }
        public DateTime UpdatedAt { get; set; }
        public RoleDto? Role { get; set; }

        public static UserDto FromEntity(Models.User user)
        {
            return new UserDto
            {
                Id = user.Id,
                RoleId = user.RoleId,
                FirstName = user.FirstName,
                LastName = user.LastName,
                UserName = user.UserName,
                Email = user.Email,
                Phone = user.Phone,
                DateofBirth = user.DateofBirth,
                Province = user.Province,
                District = user.District,
                OccupationCategory = user.OccupationCategory,
                PrimaryMobilePlatform = user.PrimaryMobilePlatform,
                YearsUsing = user.YearsUsing,
                LastLogin = user.LastLogin,
                IsActive = user.IsActive,
                IsLocked = user.IsLocked,
                CreatedDate = user.CreatedDate,
                UpdatedAt = user.UpdatedAt,
                Role = user.Role != null ? RoleDto.FromEntity(user.Role) : null,
            };
        }
    }
}
