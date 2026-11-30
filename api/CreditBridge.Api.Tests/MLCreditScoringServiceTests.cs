using creditbridgebackend.Classes;
using creditbridgebackend.Services;

namespace CreditBridge.Api.Tests;

/// <summary>Trains the model once (a few seconds) and shares it across tests.</summary>
public class MLModelFixture
{
    public MLCreditScoringService Service { get; } = new();
}

public class MLCreditScoringServiceTests : IClassFixture<MLModelFixture>
{
    private readonly MLCreditScoringService ml;
    public MLCreditScoringServiceTests(MLModelFixture fixture) => ml = fixture.Service;

    [Fact]
    public void Model_trains_on_an_80_20_split()
    {
        Assert.True(ml.IsModelTrained);
        Assert.Equal(MLCreditScoringService.SampleCount, ml.Evaluation.TrainingRows + ml.Evaluation.TestRows);
        Assert.InRange(ml.Evaluation.TestRows, 300, 500);
    }

    [Fact]
    public void Held_out_agreement_with_the_formula_stays_within_documented_bounds()
    {
        // Guards against silent regressions. Documented values (seed 42): MAE about 17.5 points, R2 about 0.96.
        var e = ml.Evaluation;
        Assert.InRange(e.MeanAbsoluteError, 0, 30);
        Assert.InRange(e.RSquared, 0.90, 1.0);
        Assert.InRange(e.PercentWithin50Points, 90, 100);
        Assert.Equal(Math.Round(e.MeanAbsoluteError / 10.0, 2), e.MaePercentOfScale, precision: 2);
    }

    [Fact]
    public void Training_is_deterministic()
    {
        var again = new MLCreditScoringService();
        Assert.Equal(ml.Evaluation.MeanAbsoluteError, again.Evaluation.MeanAbsoluteError);
        Assert.Equal(ml.Evaluation.RSquared, again.Evaluation.RSquared);
    }

    [Fact]
    public void Predictions_are_clamped_to_the_score_scale()
    {
        var extreme = new UserFinancialFeatures
        {
            IncomeEstimate = 1_000_000m, SavingsRate = 5m, TransactionsPerWeek = 10_000, AvgBalance = 1_000_000m,
            MinBalanceLast30Days = 1_000_000m, UniqueReceiversCount = 10_000, WeekendTransactionRatio = 1,
            RecurringExpenseRatio = 10m
        };
        Assert.InRange(ml.PredictScore(extreme), 0f, 1000f);
        Assert.InRange(ml.PredictScore(new UserFinancialFeatures()), 0f, 1000f);
    }
}
