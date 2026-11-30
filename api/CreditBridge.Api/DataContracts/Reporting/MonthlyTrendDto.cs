namespace creditbridgebackend.DataContracts.Reporting
{
    public class MonthlyTrendDto
    {
        public string MonthLabel { get; set; } = string.Empty;
        public decimal Income { get; set; }
        public decimal Expenditure { get; set; }
        public decimal NetSavings { get; set; }
        public int TransactionCount { get; set; }
    }
}
