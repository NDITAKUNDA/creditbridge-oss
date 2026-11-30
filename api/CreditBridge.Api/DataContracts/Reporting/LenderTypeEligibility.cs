namespace creditbridgebackend.DataContracts.Reporting
{
    public class LenderTypeEligibility
    {
        public string LenderType { get; set; } = string.Empty;
        public bool IsEligible { get; set; }
        public decimal EstimatedLimit { get; set; }
        public string InterestRangeHint { get; set; } = string.Empty;
        public string Notes { get; set; } = string.Empty;
    }
}
