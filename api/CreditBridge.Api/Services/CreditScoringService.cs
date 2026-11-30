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

            var incomeStabilityScore = ScoreIncomeStability(features);
            var transactionFrequencyScore = ScoreTransactionFrequency(features);
            var balanceHealthScore = ScoreBalanceHealth(features);
            var spendingDisciplineScore = ScoreSpendingDiscipline(features);
            var accountActivityScore = ScoreAccountActivity(features);
            var riskScore = ScoreRiskIndicators(features);

            var totalScore = (int)Math.Round(
                (incomeStabilityScore * 0.25 +
                 transactionFrequencyScore * 0.15 +
                 balanceHealthScore * 0.20 +
                 spendingDisciplineScore * 0.15 +
                 accountActivityScore * 0.10 +
                 riskScore * 0.15) * 10.0
            );
            totalScore = Math.Clamp(totalScore, 0, 1000);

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


        private static double ScoreIncomeStability(UserFinancialFeatures f)
        {
            var incomeScore = Math.Min((double)f.IncomeEstimate / 500.0, 1.0) * 60.0;
            var savingsBonus = Math.Max(Math.Min((double)f.SavingsRate, 0.5), 0) * 80.0;
            return Math.Min(incomeScore + savingsBonus, 100.0);
        }

        private static double ScoreTransactionFrequency(UserFinancialFeatures f)
        {
            return Math.Min(f.TransactionsPerWeek / 20.0, 1.0) * 100.0;
        }

        private static double ScoreBalanceHealth(UserFinancialFeatures f)
        {
            var avgScore = Math.Min((double)f.AvgBalance / 1000.0, 1.0) * 40.0;
            var minScore = Math.Min(Math.Max((double)f.MinBalanceLast30Days, 0) / 200.0, 1.0) * 30.0;
            var volatilityPenalty = Math.Min((double)f.BalanceVolatility / 500.0, 1.0) * 30.0;
            return Math.Min(avgScore + minScore + (30.0 - volatilityPenalty), 100.0);
        }

        private static double ScoreSpendingDiscipline(UserFinancialFeatures f)
        {
            var savingsScore = Math.Max(Math.Min((double)f.SavingsRate, 0.5), 0) * 120.0;
            var recurringScore = Math.Min((double)f.RecurringExpenseRatio, 1.0) * 40.0;
            return Math.Min(savingsScore + recurringScore, 100.0);
        }

        private static double ScoreAccountActivity(UserFinancialFeatures f)
        {
            var diversityScore = Math.Min(f.UniqueReceiversCount / 20.0, 1.0) * 60.0;
            var weekendScore = Math.Min(f.WeekendTransactionRatio / 0.3, 1.0) * 40.0;
            return Math.Min(diversityScore + weekendScore, 100.0);
        }

        private static double ScoreRiskIndicators(UserFinancialFeatures f)
        {
            var score = 100.0;
            score -= Math.Min(f.OverdraftLikeEvents * 10.0, 40.0);
            score -= Math.Min(f.RapidSpendingEvents * 8.0, 30.0);
            if (f.HasGamblingTransactions) score -= 30.0;
            return Math.Max(score, 0);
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
