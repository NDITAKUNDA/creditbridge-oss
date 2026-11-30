using creditbridgebackend.Classes;
using creditbridgebackend.Models;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Services
{
    public class CreditScoringService : ICreditScoringService
    {
        private readonly dbContext _db;
        private readonly ITransactionAnalysisService _transactionAnalysis;

        public CreditScoringService(dbContext db, ITransactionAnalysisService transactionAnalysis)
        {
            _db = db;
            _transactionAnalysis = transactionAnalysis;
        }

        public async Task<CreditScore> CalculateScoreAsync(int userId, int calculatedBy)
        {
            var features = await _transactionAnalysis.ExtractFeaturesAsync(userId);

            var factorScores = CreditScoreFormula.Compute(features);
            var incomeStabilityScore = factorScores.IncomeStability;
            var transactionFrequencyScore = factorScores.TransactionFrequency;
            var balanceHealthScore = factorScores.BalanceHealth;
            var spendingDisciplineScore = factorScores.SpendingDiscipline;
            var accountActivityScore = factorScores.AccountActivity;
            var riskScore = factorScores.RiskIndicators;
            var totalScore = factorScores.FinalScore;

            // Deactivate previous active score
            var previousScore = await _db.CreditScores
                .FirstOrDefaultAsync(cs => cs.UserId == userId && cs.IsActive && !cs.IsDeleted);

            int newVersion = 1;
            if (previousScore != null)
            {
                previousScore.IsActive = false;
                previousScore.UpdatedAt = DateTime.Now;
                newVersion = previousScore.Version + 1;
            }

            var creditScore = new CreditScore
            {
                UserId = userId,
                Score = totalScore,
                CalculatedAt = DateTime.Now,
                ExpiresAt = DateTime.Now.AddDays(90),
                Version = newVersion,
                IsActive = true,
                UpdatedBy = calculatedBy
            };

            _db.CreditScores.Add(creditScore);
            await _db.SaveChangesAsync();

            var factors = new List<CreditScoreFactor>
            {
                CreateFactor(creditScore.Id, "IncomeStability", 0.25m, incomeStabilityScore, features, calculatedBy,
                    $"Income estimate: {features.IncomeEstimate:F2}/month. Savings rate: {features.SavingsRate:P0}."),

                CreateFactor(creditScore.Id, "TransactionFrequency", 0.15m, transactionFrequencyScore, features, calculatedBy,
                    $"Average {features.TransactionsPerWeek:F1} transactions/week."),

                CreateFactor(creditScore.Id, "BalanceHealth", 0.20m, balanceHealthScore, features, calculatedBy,
                    $"Avg balance: {features.AvgBalance:F2}. Min (30d): {features.MinBalanceLast30Days:F2}. Volatility: {features.BalanceVolatility:F2}."),

                CreateFactor(creditScore.Id, "SpendingDiscipline", 0.15m, spendingDisciplineScore, features, calculatedBy,
                    $"Savings rate: {features.SavingsRate:P0}. Recurring expense ratio: {features.RecurringExpenseRatio:P0}."),

                CreateFactor(creditScore.Id, "AccountActivity", 0.10m, accountActivityScore, features, calculatedBy,
                    $"Unique receivers: {features.UniqueReceiversCount}. Weekend ratio: {features.WeekendTransactionRatio:P0}."),

                CreateFactor(creditScore.Id, "RiskIndicators", 0.15m, riskScore, features, calculatedBy,
                    $"Overdraft events: {features.OverdraftLikeEvents}. Rapid spending: {features.RapidSpendingEvents}. Gambling: {features.HasGamblingTransactions}.")
            };

            _db.CreditScoreFactors.AddRange(factors);
            await _db.SaveChangesAsync();

            creditScore = await _db.CreditScores
                .Include(cs => cs.CreditScoreFactors)
                .FirstAsync(cs => cs.Id == creditScore.Id);

            return creditScore;
        }

        public async Task<CreditScore?> GetCurrentScoreAsync(int userId)
        {
            return await _db.CreditScores
                .Include(cs => cs.CreditScoreFactors)
                .AsNoTracking()
                .FirstOrDefaultAsync(cs => cs.UserId == userId && cs.IsActive && !cs.IsDeleted);
        }

        public async Task<List<CreditScore>> GetScoreHistoryAsync(int userId)
        {
            return await _db.CreditScores
                .Include(cs => cs.CreditScoreFactors)
                .AsNoTracking()
                .Where(cs => cs.UserId == userId && !cs.IsDeleted)
                .OrderByDescending(cs => cs.CalculatedAt)
                .ToListAsync();
        }


        private static CreditScoreFactor CreateFactor(int creditScoreId, string name, decimal weight, double value, UserFinancialFeatures f, int updatedBy, string description)
        {
            return new CreditScoreFactor
            {
                CreditScoreId = creditScoreId,
                FactorName = name,
                Weight = weight,
                Value = (decimal)Math.Round(value, 2),
                Description = description,
                UpdatedBy = updatedBy
            };
        }
    }
}
