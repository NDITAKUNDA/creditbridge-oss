namespace creditbridgebackend.Classes
{
    public class UserFinancialFeatures
    {
        public int UserId { get; set; }

        // Time-based features
        public double TransactionsPerWeek { get; set; }
        public double WeekendTransactionRatio { get; set; }
        public double TimeBetweenTransactionsStdDev { get; set; }

        // Amount features
        public decimal AvgTransactionAmount { get; set; }
        public decimal TransactionAmountStdDev { get; set; }
        public decimal LargeTransactionRatio { get; set; } // > 80th percentile

        // Balance features
        public decimal MinBalanceLast30Days { get; set; }
        public decimal BalanceVolatility { get; set; }
        public decimal AvgBalance { get; set; }

        // Behavioral features
        public int UniqueReceiversCount { get; set; }
        public decimal IncomeEstimate { get; set; }
        public decimal SavingsRate { get; set; }
        public decimal RecurringExpenseRatio { get; set; }

        // Risk indicators
        public int OverdraftLikeEvents { get; set; } // Balance near zero
        public int RapidSpendingEvents { get; set; } // Multiple transactions in short time
        public bool HasGamblingTransactions { get; set; }
    }
}
