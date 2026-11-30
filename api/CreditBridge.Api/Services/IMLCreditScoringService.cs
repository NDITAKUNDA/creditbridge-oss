using creditbridgebackend.Classes;

namespace creditbridgebackend.Services
{
    public interface IMLCreditScoringService
    {
        bool IsModelTrained { get; }

        /// <summary>Held-out evaluation of the model against the rule-based formula.</summary>
        ModelEvaluation Evaluation { get; }

        float PredictScore(UserFinancialFeatures features);
    }

    /// <summary>
    /// How closely the ML.NET model reproduces the rule-based formula on synthetic rows it did not
    /// train on. This measures self-consistency, NOT the ability to predict loan repayment: the labels
    /// come from the formula itself, and no real repayment data exists.
    /// </summary>
    public sealed record ModelEvaluation(
        string Trainer,
        int Seed,
        int TrainingRows,
        int TestRows,
        double MeanAbsoluteError,
        double RootMeanSquaredError,
        double RSquared,
        double MaePercentOfScale,
        double PercentWithin50Points,
        string LabelSource,
        string Caveat);
}
