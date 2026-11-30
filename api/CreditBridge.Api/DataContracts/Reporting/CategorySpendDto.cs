namespace creditbridgebackend.DataContracts.Reporting
{
    public class CategorySpendDto
    {
        public string Category { get; set; } = string.Empty;
        public decimal Amount { get; set; }
        public decimal Percentage { get; set; }
        public int TransactionCount { get; set; }
    }
}
