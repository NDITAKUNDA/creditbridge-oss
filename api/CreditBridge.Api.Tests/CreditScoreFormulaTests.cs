using creditbridgebackend.Classes;
using static creditbridgebackend.Classes.CreditScoreFormula;

namespace CreditBridge.Api.Tests;

public class CreditScoreFormulaTests
{
    private static Inputs Empty() => new(
        IncomeEstimate: 0, SavingsRate: 0, TransactionsPerWeek: 0, AvgBalance: 0, MinBalanceLast30Days: 0,
        BalanceVolatility: 0, RecurringExpenseRatio: 0, UniqueReceiversCount: 0, WeekendTransactionRatio: 0,
        OverdraftLikeEvents: 0, RapidSpendingEvents: 0, HasGamblingTransactions: false);

    private static Inputs Ideal() => new(
        IncomeEstimate: 1000, SavingsRate: 0.6, TransactionsPerWeek: 40, AvgBalance: 2000, MinBalanceLast30Days: 500,
        BalanceVolatility: 0, RecurringExpenseRatio: 1, UniqueReceiversCount: 40, WeekendTransactionRatio: 0.5,
        OverdraftLikeEvents: 0, RapidSpendingEvents: 0, HasGamblingTransactions: false);

    [Fact]
    public void Weights_sum_to_one()
    {
        var sum = IncomeStabilityWeight + TransactionFrequencyWeight + BalanceHealthWeight
                + SpendingDisciplineWeight + AccountActivityWeight + RiskIndicatorsWeight;
        Assert.Equal(1.0, sum, precision: 10);
    }

    [Fact]
    public void Ideal_profile_scores_the_maximum()
    {
        var s = Compute(Ideal());
        Assert.Equal(100, s.IncomeStability);
        Assert.Equal(100, s.TransactionFrequency);
        Assert.Equal(100, s.BalanceHealth);
        Assert.Equal(100, s.SpendingDiscipline);
        Assert.Equal(100, s.AccountActivity);
        Assert.Equal(100, s.RiskIndicators);
        Assert.Equal(1000, s.FinalScore);
    }

    [Fact]
    public void Empty_profile_is_not_zero()
    {
        // With no data, BalanceHealth keeps its 30-point "no volatility" component and RiskIndicators
        // starts at 100, so total = (30 * 0.20 + 100 * 0.15) * 10 = 210.
        // Documented limitation: a person with no history still gets 210 points.
        var s = Compute(Empty());
        Assert.Equal(30, s.BalanceHealth);
        Assert.Equal(100, s.RiskIndicators);
        Assert.Equal(210, s.FinalScore);
    }

    [Theory]
    [InlineData(0, 0)]
    [InlineData(250, 30)]
    [InlineData(500, 60)]
    [InlineData(5000, 60)]
    public void Income_component_is_capped_at_500_per_month(double income, double expected)
    {
        Assert.Equal(expected, IncomeStability(Empty() with { IncomeEstimate = income }), precision: 6);
    }

    [Theory]
    [InlineData(-0.3, 0)]   // negative savings floored at 0
    [InlineData(0.25, 20)]
    [InlineData(0.9, 40)]   // capped at a 50% savings rate
    public void Savings_bonus_is_clamped_between_0_and_50_percent(double rate, double expected)
    {
        Assert.Equal(expected, IncomeStability(Empty() with { SavingsRate = rate }), precision: 6);
    }

    [Fact]
    public void Risk_penalties_are_capped_and_gambling_costs_30_points()
    {
        Assert.Equal(60, RiskIndicators(Empty() with { OverdraftLikeEvents = 99 }));   // cap 40
        Assert.Equal(70, RiskIndicators(Empty() with { RapidSpendingEvents = 99 }));   // cap 30
        Assert.Equal(70, RiskIndicators(Empty() with { HasGamblingTransactions = true }));
        Assert.Equal(0, RiskIndicators(Empty() with
        {
            OverdraftLikeEvents = 99, RapidSpendingEvents = 99, HasGamblingTransactions = true
        }));
    }

    [Fact]
    public void Balance_volatility_reduces_balance_health()
    {
        Assert.Equal(100, BalanceHealth(Ideal()));
        Assert.Equal(70, BalanceHealth(Ideal() with { BalanceVolatility = 500 }));
    }

    [Fact]
    public void Gambling_lowers_the_final_score_by_45_points()
    {
        // 30 risk points * 15% weight * 10 = 45
        var clean = Compute(Ideal()).FinalScore;
        var gambling = Compute(Ideal() with { HasGamblingTransactions = true }).FinalScore;
        Assert.Equal(45, clean - gambling);
    }

    [Fact]
    public void Features_overload_matches_inputs_overload()
    {
        var f = new UserFinancialFeatures
        {
            IncomeEstimate = 320m, SavingsRate = 0.12m, TransactionsPerWeek = 9.5, AvgBalance = 140m,
            MinBalanceLast30Days = 12m, BalanceVolatility = 80m, RecurringExpenseRatio = 0.3m,
            UniqueReceiversCount = 7, WeekendTransactionRatio = 0.2, OverdraftLikeEvents = 2,
            RapidSpendingEvents = 1, HasGamblingTransactions = false
        };
        Assert.Equal(Compute(FromFeatures(f)).Total, Compute(f).Total, precision: 10);
    }
}
