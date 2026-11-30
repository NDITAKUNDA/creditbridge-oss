using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;

namespace creditbridgebackend.Models
{
    public class Role
    {
        [Key]
        public int Id { get; set; }
        public required string Title { get; set; }
        public required string Description { get; set; }
        public required string Permissions { get; set; }
        public bool IsDeleted { get; set; } = false;
        public int UpdatedBy { get; set; } = 0; // system   
        public DateTime CreatedDate { get; set; } = DateTime.Now;
        public DateTime UpdatedAt { get; set; } = DateTime.Now;

        [JsonIgnore]
        public virtual ICollection<User> Users { get; set; } = new List<User>();
    }
}
