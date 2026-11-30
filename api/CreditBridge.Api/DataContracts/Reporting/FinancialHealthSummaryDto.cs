namespace creditbridgebackend.DataContracts.Reporting
{
    public class FinancialHealthSummaryDto
    {
        public string OverallHealth { get; set; } = string.Empty;
        public decimal AverageBalance { get; set; }
        public int ZeroBalanceEvents { get; set; }
        public decimal HighestSingleTransaction { get; set; }
        public decimal LowestBalance { get; set; }
    }
}
