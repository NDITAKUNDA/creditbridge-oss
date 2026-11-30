using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
using creditbridgebackend.Enums;

namespace creditbridgebackend.Models
{
    public class Notification
    {
        [Key]
        public int Id { get; set; }
        public int UserId { get; set; }
        public NotificationType Type { get; set; }
        public required string Title { get; set; }
        public required string Message { get; set; }
        public bool IsRead { get; set; } = false;
        public DateTime? ReadAt { get; set; }
        public DateTime CreatedDate { get; set; } = DateTime.Now;

        public virtual User? User { get; set; }
    }
}
