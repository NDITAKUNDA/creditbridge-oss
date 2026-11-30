namespace creditbridgebackend.DataContracts.Reporting
{
    public class LoanEligibilityDto
    {
        public int UserId { get; set; }
        public int CreditScore { get; set; }
        public string ScoreTier { get; set; } = string.Empty;
        public bool IsEligible { get; set; }
        public decimal EstimatedMaxLoanAmount { get; set; }
        public string Currency { get; set; } = "USD";
        public List<LenderTypeEligibility> LenderOptions { get; set; } = new();
        public string EligibilitySummary { get; set; } = string.Empty;
        public DateTime GeneratedAt { get; set; } = DateTime.UtcNow;
    }
}
