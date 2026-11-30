using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.DataContracts.Currency
{
    public class ManipulateCurrency
    {
        public int Id { get; set; }

        [Required]
        public required string Name { get; set; }

        [Required]
        [StringLength(10)]
        public required string Code { get; set; }

        public bool IsActive { get; set; }
    }
}
