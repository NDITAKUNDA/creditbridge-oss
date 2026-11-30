using System.ComponentModel.DataAnnotations;
using creditbridgebackend.Enums;

namespace creditbridgebackend.DataContracts.CreditApplication
{
    public class ManipulateCreditApplication
    {
        public int Id { get; set; }
        public int UserId { get; set; }
        public int LenderId { get; set; }
        public int? CreditScoreId { get; set; }

        [Range(0.01, (double)decimal.MaxValue, ErrorMessage = "Requested amount must be greater than 0.")]
        public decimal RequestedAmount { get; set; }

        public int CurrencyId { get; set; }
        public CreditApplicationStatus Status { get; set; }
        public string? DecisionNotes { get; set; }
        public DateTime? DecisionDate { get; set; }
    }
}
