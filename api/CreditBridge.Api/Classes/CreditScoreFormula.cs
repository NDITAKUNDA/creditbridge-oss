namespace creditbridgebackend.Classes
{
    /// <summary>
    /// The transparent six-factor CreditBridge formula (0–1000). This is the single source of truth:
    /// it is used to score users and to label the ML cross-check model's synthetic training data,
    /// and it is documented for humans at GET /credit-scores/formula.
    /// </summary>
    public static class CreditScoreFormula
    {
        public const double IncomeStabilityWeight = 0.25;
        public const double TransactionFrequencyWeight = 0.15;
        public const double BalanceHealthWeight = 0.20;
        public const double SpendingDisciplineWeight = 0.15;
        public const double AccountActivityWeight = 0.10;
        public const double RiskIndicatorsWeight = 0.15;

        /// <summary>Formula inputs, decoupled from storage types so the ML pipeline can reuse them.</summary>
        public readonly record struct Inputs(
            double IncomeEstimate,
            double SavingsRate,
            double TransactionsPerWeek,
            double AvgBalance,
            double MinBalanceLast30Days,
            double BalanceVolatility,
            double RecurringExpenseRatio,
            double UniqueReceiversCount,
            double WeekendTransactionRatio,
            double OverdraftLikeEvents,
            double RapidSpendingEvents,
            bool HasGamblingTransactions);

        /// <summary>Each factor's sub-score on a 0–100 scale.</summary>
        public readonly record struct FactorScores(
            double IncomeStability,
            double TransactionFrequency,
            double BalanceHealth,
            double SpendingDiscipline,
            double AccountActivity,
            double RiskIndicators)
        {
            /// <summary>Unrounded weighted total on the 0–1000 scale.</summary>
            public double Total => Math.Clamp(
                (IncomeStability * IncomeStabilityWeight +
                 TransactionFrequency * TransactionFrequencyWeight +
                 BalanceHealth * BalanceHealthWeight +
                 SpendingDiscipline * SpendingDisciplineWeight +
                 AccountActivity * AccountActivityWeight +
                 RiskIndicators * RiskIndicatorsWeight) * 10.0,
                0, 1000);

            /// <summary>The published integer score.</summary>
            public int FinalScore => (int)Math.Round(Total);
        }

        public static Inputs FromFeatures(UserFinancialFeatures f) => new(
            IncomeEstimate: (double)f.IncomeEstimate,
            SavingsRate: (double)f.SavingsRate,
            TransactionsPerWeek: f.TransactionsPerWeek,
            AvgBalance: (double)f.AvgBalance,
            MinBalanceLast30Days: (double)f.MinBalanceLast30Days,
            BalanceVolatility: (double)f.BalanceVolatility,
            RecurringExpenseRatio: (double)f.RecurringExpenseRatio,
            UniqueReceiversCount: f.UniqueReceiversCount,
            WeekendTransactionRatio: f.WeekendTransactionRatio,
            OverdraftLikeEvents: f.OverdraftLikeEvents,
            RapidSpendingEvents: f.RapidSpendingEvents,
            HasGamblingTransactions: f.HasGamblingTransactions);

        public static FactorScores Compute(UserFinancialFeatures f) => Compute(FromFeatures(f));

        public static FactorScores Compute(Inputs i) => new(
            IncomeStability: IncomeStability(i),
            TransactionFrequency: TransactionFrequency(i),
            BalanceHealth: BalanceHealth(i),
            SpendingDiscipline: SpendingDiscipline(i),
            AccountActivity: AccountActivity(i),
            RiskIndicators: RiskIndicators(i));

        public static double IncomeStability(Inputs i)
        {
            var incomeScore = Math.Min(i.IncomeEstimate / 500.0, 1.0) * 60.0;
            var savingsBonus = Math.Max(Math.Min(i.SavingsRate, 0.5), 0) * 80.0;
            return Math.Min(incomeScore + savingsBonus, 100.0);
        }

        public static double TransactionFrequency(Inputs i) =>
            Math.Min(i.TransactionsPerWeek / 20.0, 1.0) * 100.0;

        public static double BalanceHealth(Inputs i)
        {
            var avgScore = Math.Min(i.AvgBalance / 1000.0, 1.0) * 40.0;
            var minScore = Math.Min(Math.Max(i.MinBalanceLast30Days, 0) / 200.0, 1.0) * 30.0;
            var volatilityPenalty = Math.Min(i.BalanceVolatility / 500.0, 1.0) * 30.0;
            return Math.Min(avgScore + minScore + (30.0 - volatilityPenalty), 100.0);
        }

        public static double SpendingDiscipline(Inputs i)
        {
            var savingsScore = Math.Max(Math.Min(i.SavingsRate, 0.5), 0) * 120.0;
            var recurringScore = Math.Min(i.RecurringExpenseRatio, 1.0) * 40.0;
            return Math.Min(savingsScore + recurringScore, 100.0);
        }

        public static double AccountActivity(Inputs i)
        {
            var diversityScore = Math.Min(i.UniqueReceiversCount / 20.0, 1.0) * 60.0;
            var weekendScore = Math.Min(i.WeekendTransactionRatio / 0.3, 1.0) * 40.0;
            return Math.Min(diversityScore + weekendScore, 100.0);
        }

        public static double RiskIndicators(Inputs i)
        {
            var score = 100.0;
            score -= Math.Min(i.OverdraftLikeEvents * 10.0, 40.0);
            score -= Math.Min(i.RapidSpendingEvents * 8.0, 30.0);
            if (i.HasGamblingTransactions) score -= 30.0;
            return Math.Max(score, 0);
        }
    }
}
