using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.Models
{
    public class Currency
    {
        [Key]
        public int Id { get; set; }
        public required string Name { get; set; }
        public required string Code { get; set; }
        public int UpdatedBy { get; set; }
        public bool IsActive { get; set; } = true;
        public bool IsDeleted { get; set; } = false;
        public DateTime CreatedDate { get; set; } = DateTime.Now;
        public DateTime UpdatedAt { get; set; } = DateTime.Now;
    }
}
