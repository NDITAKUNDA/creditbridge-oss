using creditbridgebackend.Enums;

namespace creditbridgebackend.DataContracts.CreditApplication
{
    public class UpdateCreditApplicationStatus
    {
        public CreditApplicationStatus Status { get; set; }
        public string? DecisionNotes { get; set; }
    }
}
