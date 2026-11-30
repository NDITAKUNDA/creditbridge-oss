using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.Models
{
    public class LenderUser
    {
        [Key]
        public int Id { get; set; }
        public int LenderId { get; set; }
        public int UserId { get; set; }
        public DateTime AssignedAt { get; set; } = DateTime.Now;
        public bool IsActive { get; set; } = true;

        public virtual Lender? Lender { get; set; }
        public virtual User? User { get; set; }
    }
}
