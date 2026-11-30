using creditbridgebackend.DataContracts.User;

namespace creditbridgebackend.DataContracts.Lender
{
    public class LenderUserDto
    {
        public int Id { get; set; }
        public int LenderId { get; set; }
        public int UserId { get; set; }
        public DateTime AssignedAt { get; set; }
        public bool IsActive { get; set; }
        public UserDto? User { get; set; }

        public static LenderUserDto FromEntity(Models.LenderUser lu)
        {
            return new LenderUserDto
            {
                Id = lu.Id,
                LenderId = lu.LenderId,
                UserId = lu.UserId,
                AssignedAt = lu.AssignedAt,
                IsActive = lu.IsActive,
                User = lu.User != null ? UserDto.FromEntity(lu.User) : null
            };
        }
    }
}
