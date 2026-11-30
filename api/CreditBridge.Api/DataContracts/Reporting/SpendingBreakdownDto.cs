namespace creditbridgebackend.DataContracts.Reporting
{
    public class SpendingBreakdownDto
    {
        public decimal TotalIncome { get; set; }
        public decimal TotalExpenditure { get; set; }
        public decimal NetSavings { get; set; }
        public List<CategorySpendDto> ByCategory { get; set; } = new();
    }
}
