using creditbridgebackend.Models;

namespace creditbridgebackend.DataContracts.Auth
{
    public class RoleDto
    {
        public int Id { get; set; }
        public string Title { get; set; } = default!;
        public string Description { get; set; } = default!;
        public string Permissions { get; set; } = default!;

        public static RoleDto FromEntity(Role role)
        {
            return new RoleDto
            {
                Id = role.Id,
                Title = role.Title,
                Description = role.Description,
                Permissions = role.Permissions
            };
        }
    }
}
