namespace creditbridgebackend.DataContracts.Reporting
{
    public class RiskProfileDto
    {
        public int UserId { get; set; }
        public string FullName { get; set; } = string.Empty;
        public int CreditScore { get; set; }
        public string RiskBand { get; set; } = string.Empty;
        public string RepaymentLikelihood { get; set; } = string.Empty;
        public decimal EstimatedMonthlyIncome { get; set; }
        public decimal AverageMonthlyExpenditure { get; set; }
        public decimal DisposableIncome { get; set; }
        public decimal SavingsRate { get; set; }
        public int OverdraftEvents { get; set; }
        public int RapidSpendingEvents { get; set; }
        public bool HasGamblingActivity { get; set; }
        public int DuplicateFlagCount { get; set; }
        public string TransactionConsistency { get; set; } = string.Empty;
        public double TransactionsPerWeek { get; set; }
        public List<string> KeyRiskFlags { get; set; } = new();
        public List<string> PositiveSignals { get; set; } = new();
        public DateTime GeneratedAt { get; set; } = DateTime.UtcNow;
    }
}
