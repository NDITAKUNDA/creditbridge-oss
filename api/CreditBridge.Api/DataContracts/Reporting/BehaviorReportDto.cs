namespace creditbridgebackend.DataContracts.Reporting
{
    public class BehaviorReportDto
    {
        public int UserId { get; set; }
        public SpendingBreakdownDto SpendingBreakdown { get; set; } = new();
        public List<MonthlyTrendDto> MonthlyTrends { get; set; } = new();
        public List<TopMerchantDto> TopMerchants { get; set; } = new();
        public PeakActivityDto PeakActivity { get; set; } = new();
        public FinancialHealthSummaryDto HealthSummary { get; set; } = new();
        public DateTime GeneratedAt { get; set; } = DateTime.UtcNow;
    }
}
