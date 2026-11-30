namespace creditbridgebackend.DataContracts.Transaction
{
    public class TransactionStatisticsDto
    {
        public decimal TotalIncome { get; set; }
        public decimal TotalExpenses { get; set; }
        public decimal NetFlow { get; set; }
        public int TotalTransactions { get; set; }
        public decimal AvgTransactionAmount { get; set; }
        public List<MonthlySummary> MonthlyTrend { get; set; } = new();
        public List<CategoryBreakdown> CategoryBreakdown { get; set; } = new();
    }

    public class MonthlySummary
    {
        public string Month { get; set; } = default!;
        public decimal Income { get; set; }
        public decimal Expenses { get; set; }
        public int TransactionCount { get; set; }
    }

    public class CategoryBreakdown
    {
        public string Category { get; set; } = default!;
        public decimal TotalAmount { get; set; }
        public int Count { get; set; }
        public decimal Percentage { get; set; }
    }
}
