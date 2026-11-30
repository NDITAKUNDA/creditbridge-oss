using creditbridgebackend.Classes;
using creditbridgebackend.DataContracts.Reporting;
using creditbridgebackend.Enums;
using creditbridgebackend.Models;
using creditbridgebackend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("reporting")]
    public class ReportingController : ControllerBase
    {
        private readonly dbContext db;
        private readonly ICreditScoringService scoring;
        private readonly ITransactionAnalysisService analysis;

        public ReportingController(dbContext _db, ICreditScoringService _scoring, ITransactionAnalysisService _analysis)
        {
            db = _db;
            scoring = _scoring;
            analysis = _analysis;
        }

        [HttpGet("{userId}/loan-eligibility")]
        [Authorize(Policy = "CreditScores.View")]
        public async Task<ActionResult<LoanEligibilityDto>> GetLoanEligibility(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!await AccessControl.CanViewCreditDataAsync(db, loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var score = await scoring.GetCurrentScoreAsync(userId);
                if (score == null)
                    return NotFound(new { message = "No active credit score found. Please calculate a score first." });

                var features = await analysis.ExtractFeaturesAsync(userId);
                var tier = GetTier(score.Score);

                var monthlyDisposable = Math.Max(features.IncomeEstimate * (decimal)features.SavingsRate, 5m);
                var maxLoan = Math.Round(monthlyDisposable * 3m, 2);

                var options = BuildLenderOptions(score.Score, maxLoan, features);

                var summary = score.Score switch
                {
                    >= 800 => $"With a {tier} score of {score.Score}, you qualify for the best loan products available. Multiple lender types will compete for your business.",
                    >= 650 => $"Your {tier} score of {score.Score} makes you eligible for most loan products. A few premium options require a higher score.",
                    >= 500 => $"Your {tier} score of {score.Score} means you qualify for standard loan products. Improving your score will unlock better rates.",
                    >= 300 => $"Your {tier} score of {score.Score} gives you access to small, short-term loan products only. Raising your score will significantly expand your options.",
                    _ => $"Your current score of {score.Score} is below most lenders' minimum thresholds. Focus on improving your score before applying."
                };

                return new LoanEligibilityDto
                {
                    UserId = userId,
                    CreditScore = score.Score,
                    ScoreTier = tier,
                    IsEligible = score.Score >= 300,
                    EstimatedMaxLoanAmount = maxLoan,
                    Currency = "USD",
                    LenderOptions = options,
                    EligibilitySummary = summary
                };
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"Loan eligibility report failed: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{userId}/risk-profile")]
        [Authorize(Policy = "CreditScores.View")]
        public async Task<ActionResult<RiskProfileDto>> GetRiskProfile(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!await AccessControl.CanViewCreditDataAsync(db, loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var user = await db.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId && !u.IsDeleted);
                if (user == null) return NotFound(new { message = "User not found." });

                var score = await scoring.GetCurrentScoreAsync(userId);
                if (score == null)
                    return NotFound(new { message = "No active credit score found for this user." });

                var features = await analysis.ExtractFeaturesAsync(userId);

                var duplicateCount = await db.TransactionDuplicates
                    .CountAsync(d => d.UserId == userId && d.IsConfirmedDuplicate && !d.IsDeleted);

                var riskBand = score.Score switch
                {
                    >= 800 => "Low",
                    >= 650 => "Low-Medium",
                    >= 500 => "Medium",
                    >= 300 => "High",
                    _ => "Very High"
                };

                var repaymentPct = Math.Round(30 + (score.Score / 1000.0) * 65, 1);

                var monthlyIncome = features.IncomeEstimate;
                var monthlyExpenses = monthlyIncome * (1m - features.SavingsRate);
                var disposable = monthlyIncome - monthlyExpenses;

                var txConsistency = features.TimeBetweenTransactionsStdDev switch
                {
                    < 24 => "High",
                    < 72 => "Medium",
                    _ => "Low"
                };

                var riskFlags = new List<string>();
                if (features.OverdraftLikeEvents > 0)
                    riskFlags.Add($"{features.OverdraftLikeEvents} near-zero balance event(s) detected.");
                if (features.RapidSpendingEvents > 0)
                    riskFlags.Add($"{features.RapidSpendingEvents} rapid-spending burst(s) detected.");
                if (features.HasGamblingTransactions)
                    riskFlags.Add("Gambling-related transaction activity detected.");
                if (duplicateCount > 0)
                    riskFlags.Add($"{duplicateCount} confirmed duplicate transaction(s) — possible data integrity concern.");
                if (features.SavingsRate < 0.05m)
                    riskFlags.Add("Savings rate below 5% — limited financial buffer.");

                var positiveSignals = new List<string>();
                if (features.IncomeEstimate > 0)
                    positiveSignals.Add($"Consistent income detected (≈${features.IncomeEstimate:F0}/month).");
                if (features.RecurringExpenseRatio > 0.3m)
                    positiveSignals.Add("Pays recurring commitments (rent/utilities) regularly.");
                if (features.UniqueReceiversCount > 10)
                    positiveSignals.Add("Broad payment network — active economic participant.");
                if (features.TransactionsPerWeek > 5)
                    positiveSignals.Add("High transaction frequency — rich data history available.");

                return new RiskProfileDto
                {
                    UserId = userId,
                    FullName = $"{user.FirstName} {user.LastName}",
                    CreditScore = score.Score,
                    RiskBand = riskBand,
                    RepaymentLikelihood = $"{repaymentPct}% estimated on-time repayment probability",
                    EstimatedMonthlyIncome = monthlyIncome,
                    AverageMonthlyExpenditure = monthlyExpenses,
                    DisposableIncome = disposable,
                    SavingsRate = features.SavingsRate,
                    OverdraftEvents = features.OverdraftLikeEvents,
                    RapidSpendingEvents = features.RapidSpendingEvents,
                    HasGamblingActivity = features.HasGamblingTransactions,
                    DuplicateFlagCount = duplicateCount,
                    TransactionConsistency = txConsistency,
                    TransactionsPerWeek = Math.Round(features.TransactionsPerWeek, 1),
                    KeyRiskFlags = riskFlags,
                    PositiveSignals = positiveSignals
                };
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"Risk profile report failed: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{userId}/behavior")]
        [Authorize(Policy = "Transactions.View")]
        public async Task<ActionResult<BehaviorReportDto>> GetBehaviorReport(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!AccessControl.IsSelfOrAdmin(loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var transactions = await db.Transactions
                    .AsNoTracking()
                    .Where(t => t.UserId == userId && !t.IsDeleted)
                    .OrderBy(t => t.Date)
                    .ToListAsync();

                if (transactions.Count == 0)
                    return NotFound(new { message = "No transaction data found for this user." });

                var income = transactions.Where(t => t.Direction == TransactionDirection.In).Sum(t => t.Amount);
                var expenditure = transactions.Where(t => t.Direction == TransactionDirection.Out).Sum(t => t.Amount);

                var byCategory = transactions
                    .Where(t => t.Direction == TransactionDirection.Out)
                    .GroupBy(t => t.Category.ToString())
                    .Select(g => new CategorySpendDto
                    {
                        Category = g.Key,
                        Amount = g.Sum(t => t.Amount),
                        TransactionCount = g.Count(),
                        Percentage = expenditure > 0 ? Math.Round(g.Sum(t => t.Amount) / expenditure * 100, 1) : 0
                    })
                    .OrderByDescending(c => c.Amount)
                    .ToList();

                var monthlyTrends = transactions
                    .GroupBy(t => new { t.Date.Year, t.Date.Month })
                    .OrderBy(g => g.Key.Year).ThenBy(g => g.Key.Month)
                    .TakeLast(6)
                    .Select(g => new MonthlyTrendDto
                    {
                        MonthLabel = new DateTime(g.Key.Year, g.Key.Month, 1).ToString("MMM yyyy"),
                        Income = g.Where(t => t.Direction == TransactionDirection.In).Sum(t => t.Amount),
                        Expenditure = g.Where(t => t.Direction == TransactionDirection.Out).Sum(t => t.Amount),
                        NetSavings = g.Where(t => t.Direction == TransactionDirection.In).Sum(t => t.Amount) - g.Where(t => t.Direction == TransactionDirection.Out).Sum(t => t.Amount),
                        TransactionCount = g.Count()
                    })
                    .ToList();

                var topMerchants = transactions
                    .Where(t => !string.IsNullOrWhiteSpace(t.MerchantName) && t.Direction == TransactionDirection.Out)
                    .GroupBy(t => t.MerchantName!)
                    .Select(g => new TopMerchantDto
                    {
                        MerchantName = g.Key,
                        TotalSpent = g.Sum(t => t.Amount),
                        TransactionCount = g.Count()
                    })
                    .OrderByDescending(m => m.TotalSpent)
                    .Take(10)
                    .ToList();

                var peakDay = transactions
                    .GroupBy(t => t.Date.DayOfWeek)
                    .OrderByDescending(g => g.Count())
                    .First().Key.ToString();

                var peakHour = transactions
                    .GroupBy(t => t.Date.Hour)
                    .OrderByDescending(g => g.Count())
                    .First().Key;

                var weekendCount = transactions.Count(t => t.Date.DayOfWeek == DayOfWeek.Saturday || t.Date.DayOfWeek == DayOfWeek.Sunday);
                var eveningCount = transactions.Count(t => t.Date.Hour >= 18);

                var balances = transactions.Select(t => t.Balance).ToList();
                var zeroBalanceEvents = transactions.Count(t => t.Balance < 1.0m);
                var overallHealth = zeroBalanceEvents == 0 && income > expenditure ? "Stable" : zeroBalanceEvents > 3 || income < expenditure ? "At Risk" : "Improving";

                return new BehaviorReportDto
                {
                    UserId = userId,
                    SpendingBreakdown = new SpendingBreakdownDto
                    {
                        TotalIncome = income,
                        TotalExpenditure = expenditure,
                        NetSavings = income - expenditure,
                        ByCategory = byCategory
                    },
                    MonthlyTrends = monthlyTrends,
                    TopMerchants = topMerchants,
                    PeakActivity = new PeakActivityDto
                    {
                        PeakDayOfWeek = peakDay,
                        PeakHourOfDay = peakHour,
                        WeekendTransactionRatio = transactions.Count > 0 ? Math.Round((double)weekendCount / transactions.Count, 3) : 0,
                        EveningTransactionRatio = transactions.Count > 0 ? Math.Round((double)eveningCount / transactions.Count, 3) : 0
                    },
                    HealthSummary = new FinancialHealthSummaryDto
                    {
                        OverallHealth = overallHealth,
                        AverageBalance = balances.Count > 0 ? Math.Round(balances.Average(), 2) : 0,
                        ZeroBalanceEvents = zeroBalanceEvents,
                        HighestSingleTransaction = transactions.Max(t => t.Amount),
                        LowestBalance = balances.Count > 0 ? balances.Min() : 0
                    }
                };
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"Behavior report failed: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        #region Helpers

        private static string GetTier(int score) => score switch
        {
            >= 800 => "Excellent",
            >= 650 => "Very Good",
            >= 500 => "Good",
            >= 300 => "Fair",
            _ => "Poor"
        };

        private static List<LenderTypeEligibility> BuildLenderOptions(int score, decimal maxLoan, Classes.UserFinancialFeatures f)
        {
            var options = new List<LenderTypeEligibility>();

            // Microfinance (lowest threshold)
            options.Add(new LenderTypeEligibility
            {
                LenderType = "Microfinance Institution",
                IsEligible = score >= 250,
                EstimatedLimit = score >= 250 ? Math.Min(maxLoan * 0.5m, 200m) : 0,
                InterestRangeHint = "15–25% per month",
                Notes = score >= 250 ? "Suitable for emergency or working-capital loans up to $200."
                    : "Score too low. Raise to 250+ to qualify."
            });

            // SACCO / Cooperative
            options.Add(new LenderTypeEligibility
            {
                LenderType = "SACCO / Savings Cooperative",
                IsEligible = score >= 400,
                EstimatedLimit = score >= 400 ? Math.Min(maxLoan, 500m) : 0,
                InterestRangeHint = "5–12% per month",
                Notes = score >= 400 ? "Membership-based lender. Lower rates, typically requires 3 months of saving history."
                    : "Improve your score to 400+ to qualify."
            });

            // Fintech / Digital lender
            options.Add(new LenderTypeEligibility
            {
                LenderType = "Digital / Fintech Lender",
                IsEligible = score >= 500,
                EstimatedLimit = score >= 500 ? Math.Min(maxLoan * 1.5m, 1000m) : 0,
                InterestRangeHint = "8–18% per month",
                Notes = score >= 500 ? "Fast-approval digital loans. Fully based on your mobile money profile."
                    : "A score of 500+ is required for most digital lenders."
            });

            // Commercial bank
            options.Add(new LenderTypeEligibility
            {
                LenderType = "Commercial Bank",
                IsEligible = score >= 650,
                EstimatedLimit = score >= 650 ? Math.Min(maxLoan * 3m, 5000m) : 0,
                InterestRangeHint = "3–8% per month",
                Notes = score >= 650 ? "Bank loans at the best rates. May require additional documentation."
                    : "Commercial banks typically require a 'Very Good' score (650+)."
            });

            return options;
        }

        #endregion
    }
}
