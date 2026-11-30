using creditbridgebackend.DataContracts.User;

namespace creditbridgebackend.DataContracts.AuditLog
{
    public class AuditLogDto
    {
        public int Id { get; set; }
        public int? UserId { get; set; }
        public required string Action { get; set; }
        public required string EntityType { get; set; }
        public int? EntityId { get; set; }
        public string? Details { get; set; }
        public string? IpAddress { get; set; }
        public DateTime Timestamp { get; set; }

        public UserDto? User { get; set; }

        public static AuditLogDto FromEntity(Models.AuditLog log)
        {
            return new AuditLogDto
            {
                Id = log.Id,
                UserId = log.UserId,
                Action = log.Action.ToString(),
                EntityType = log.EntityType,
                EntityId = log.EntityId,
                Details = log.Details,
                IpAddress = log.IpAddress,
                Timestamp = log.Timestamp,
                User = log.User != null ? UserDto.FromEntity(log.User) : null
            };
        }
    }
}
