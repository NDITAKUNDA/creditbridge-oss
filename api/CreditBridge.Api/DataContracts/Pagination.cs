using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.DataContracts
{
    public class Pagination
    {
        [Range(1, 100)]
        public int? Size { get; set; } = 100;
        [Range(1, int.MaxValue)]
        public int? Page { get; set; } = 1;
        public string? Term { get; set; }
    }
}
