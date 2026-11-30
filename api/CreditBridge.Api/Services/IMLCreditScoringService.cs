using creditbridgebackend.Classes;

namespace creditbridgebackend.Services
{
    public interface IMLCreditScoringService
    {
        bool IsModelTrained { get; }
        float PredictScore(UserFinancialFeatures features);
    }
}
