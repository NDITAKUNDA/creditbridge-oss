using creditbridgebackend.Enums;
using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.Models
{
    public class AuditLog
    {
        [Key]
        public int Id { get; set; }
        public int? UserId { get; set; }
        public AuditAction Action { get; set; }
        public required string EntityType { get; set; }
        public int? EntityId { get; set; }
        public string? Details { get; set; }
        public string? IpAddress { get; set; }
        public DateTime Timestamp { get; set; } = DateTime.Now;

        public virtual User? User { get; set; }
    }
}
