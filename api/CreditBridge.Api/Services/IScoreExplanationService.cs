using creditbridgebackend.DataContracts.CreditScore;

namespace creditbridgebackend.Services
{
    public interface IScoreExplanationService
    {
        Task<ScoreExplanationDto> ExplainScoreAsync(int userId);
    }
}
