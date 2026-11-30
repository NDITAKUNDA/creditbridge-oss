using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.DataContracts.User
{
    public class UpdateUserDto
    {
        public int Id { get; set; }
        public int RoleId { get; set; }

        [Required]
        public required string FirstName { get; set; }

        [Required]
        public required string LastName { get; set; }

        [EmailAddress]
        public string? Email { get; set; }

        public string? Password { get; set; }

        [Required]
        public required string Phone { get; set; }

        public DateTime? DateofBirth { get; set; }
        public string? Province { get; set; }
        public string? District { get; set; }
        public int OccupationCategory { get; set; }
        public int PrimaryMobilePlatform { get; set; }
        public int YearsUsing { get; set; }
        public bool IsActive { get; set; }
        public bool IsLocked { get; set; }
    }
}
