using creditbridgebackend.Models;

namespace creditbridgebackend.Services
{
    public interface ICreditScoringService
    {
        Task<CreditScore> CalculateScoreAsync(int userId, int calculatedBy);
        Task<CreditScore?> GetCurrentScoreAsync(int userId);
        Task<List<CreditScore>> GetScoreHistoryAsync(int userId);
    }
}
