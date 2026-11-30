using creditbridgebackend.Classes;
using creditbridgebackend.DataContracts.CreditScore;
using creditbridgebackend.Models;
using creditbridgebackend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("credit-scores")]
    public class CreditScoreController : ControllerBase
    {
        private readonly dbContext db;
        private readonly ICreditScoringService scoringService;
        private readonly ICreditReportService reportService;
        private readonly IScoreExplanationService explanationService;
        private readonly IMLCreditScoringService mlService;
        private readonly ITransactionAnalysisService analysisService;

        public CreditScoreController(dbContext db, ICreditScoringService _scoringService, ICreditReportService _reportService, IScoreExplanationService _explanationService,
            IMLCreditScoringService _mlService, ITransactionAnalysisService _analysisService)
        {
            this.db = db;
            scoringService = _scoringService;
            reportService = _reportService;
            explanationService = _explanationService;
            mlService = _mlService;
            analysisService = _analysisService;
        }

        /// <summary>
        /// Training details and held-out metrics for the ML.NET cross-check model.
        /// </summary>
        [HttpGet("model-info")]
        [Authorize(Policy = "CreditScores.View")]
        public ActionResult<ModelEvaluation> GetModelInfo()
        {
            if (!mlService.IsModelTrained) return StatusCode(StatusCodes.Status503ServiceUnavailable, new { message = "ML model is not trained." });
            return mlService.Evaluation;
        }

        /// <summary>
        /// Compares the rule-based score with the ML model's prediction for a user's current transactions.
        /// The rule-based score is the official one; the ML value is a consistency check only.
        /// </summary>
        [HttpGet("{userId}/ml-crosscheck")]
        [Authorize(Policy = "CreditScores.View")]
        public async Task<ActionResult> GetMlCrossCheck(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!await AccessControl.CanViewCreditDataAsync(db, loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var features = await analysisService.ExtractFeaturesAsync(userId);
                var ruleBased = CreditScoreFormula.Compute(features).FinalScore;
                var ml = (int)Math.Round(mlService.PredictScore(features));
                var difference = ml - ruleBased;

                return Ok(new
                {
                    UserId = userId,
                    RuleBasedScore = ruleBased,
                    MlCrossCheckScore = ml,
                    DifferencePoints = difference,
                    DifferencePercentOfScale = Math.Round(Math.Abs(difference) / 1000.0 * 100.0, 1),
                    Agreement = Math.Abs(difference) <= 50 ? "Agrees" : "Disagrees by more than 50 points: review the inputs",
                    Note = "Computed from the user's current transactions. The rule-based score is authoritative; the ML model was trained on synthetic labels produced by the same formula.",
                    Model = mlService.Evaluation
                });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred during ML cross-check: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("calculate")]
        [Authorize(Policy = "CreditScores.Create")]
        public async Task<ActionResult<CreditScoreDto>> Calculate()
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();

                var score = await scoringService.CalculateScoreAsync(loggedInUser.Id, loggedInUser.Id);
                return CreditScoreDto.FromEntity(score);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while calculating credit score: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{userId}")]
        [Authorize(Policy = "CreditScores.View")]
        public async Task<ActionResult<CreditScoreDto>> GetCurrent(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!await AccessControl.CanViewCreditDataAsync(db, loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var score = await scoringService.GetCurrentScoreAsync(userId);
                if (score == null) return NotFound(new { message = "No active credit score found for this user." });

                return CreditScoreDto.FromEntity(score);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching credit score: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{userId}/history")]
        [Authorize(Policy = "CreditScores.View")]
        public async Task<ActionResult<List<CreditScoreDto>>> GetHistory(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!await AccessControl.CanViewCreditDataAsync(db, loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var scores = await scoringService.GetScoreHistoryAsync(userId);
                return scores.Select(CreditScoreDto.FromEntity).ToList();
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching credit score history: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{userId}/factors")]
        [Authorize(Policy = "CreditScores.View")]
        public async Task<ActionResult<List<CreditScoreFactorDto>>> GetFactors(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!await AccessControl.CanViewCreditDataAsync(db, loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var score = await scoringService.GetCurrentScoreAsync(userId);
                if (score == null) return NotFound(new { message = "No active credit score found for this user." });

                var factors = score.CreditScoreFactors?.Select(CreditScoreFactorDto.FromEntity).ToList() ?? new();
                return factors;
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching credit score factors: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpPost("{userId}/refresh")]
        [Authorize(Policy = "CreditScores.Edit")]
        public async Task<ActionResult<CreditScoreDto>> Refresh(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!AccessControl.IsSelfOrAdmin(loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var score = await scoringService.CalculateScoreAsync(userId, loggedInUser.Id);
                return CreditScoreDto.FromEntity(score);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while refreshing credit score: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{userId}/insights")]
        [Authorize(Policy = "CreditScores.View")]
        public async Task<ActionResult<CreditScoreInsightsDto>> GetInsights(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!await AccessControl.CanViewCreditDataAsync(db, loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var currentScore = await scoringService.GetCurrentScoreAsync(userId);
                if (currentScore == null)
                    return NotFound(new { message = "No active credit score found for this user." });

                var history = await scoringService.GetScoreHistoryAsync(userId);
                var previousScore = history.Count > 1 ? history[1] : null;

                // Calculate percentile: what % of all users have a lower score
                var allActiveScores = await db.CreditScores
                    .AsNoTracking()
                    .Where(cs => cs.IsActive)
                    .Select(cs => cs.Score)
                    .ToListAsync();

                double percentile = 0;
                if (allActiveScores.Count > 1)
                {
                    var lowerCount = allActiveScores.Count(s => s < currentScore.Score);
                    percentile = Math.Round((double)lowerCount / allActiveScores.Count * 100, 1);
                }

                var scoreChange = previousScore != null ? currentScore.Score - previousScore.Score : 0;

                var trendDirection = scoreChange > 0 ? "Improving" : scoreChange < 0 ? "Declining" : "Stable";

                var tier = currentScore.Score switch
                {
                    >= 800 => "Excellent",
                    >= 650 => "Very Good",
                    >= 500 => "Good",
                    >= 300 => "Fair",
                    _ => "Poor"
                };

                // Determine strongest and weakest factors
                var factors = currentScore.CreditScoreFactors?.OrderByDescending(f => f.Value).ToList();
                var strongestFactor = factors?.FirstOrDefault()?.FactorName;
                var weakestFactor = factors?.LastOrDefault()?.FactorName;

                // Generate improvement tips based on score
                var tips = new List<string>();
                if (currentScore.Score < 500)
                    tips.Add("Increase transaction frequency to demonstrate consistent financial activity.");
                if (currentScore.Score < 650)
                    tips.Add("Maintain a higher savings rate by reducing discretionary spending.");
                if (currentScore.Score < 800)
                    tips.Add("Build a longer transaction history to strengthen your credit profile.");

                if (factors != null)
                {
                    foreach (var factor in factors.Where(f => f.Value < 0.5m).Take(2))
                    {
                        tips.Add($"Improve your {factor.FactorName} score — currently below average.");
                    }
                }

                return new CreditScoreInsightsDto
                {
                    CurrentScore = currentScore.Score,
                    Tier = tier,
                    Percentile = percentile,
                    PreviousScore = previousScore?.Score,
                    ScoreChange = scoreChange,
                    TrendDirection = trendDirection,
                    Tips = tips,
                    StrongestFactor = strongestFactor,
                    WeakestFactor = weakestFactor
                };
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while fetching credit score insights: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{userId}/report")]
        [Authorize(Policy = "CreditScores.View")]
        public async Task<ActionResult> GetReport(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!await AccessControl.CanViewCreditDataAsync(db, loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var pdfBytes = await reportService.GenerateReportAsync(userId);
                return File(pdfBytes, "application/pdf", $"CreditReport_{userId}_{DateTime.Now:yyyyMMdd}.pdf");
            }
            catch (ArgumentException ex)
            {
                return NotFound(new { message = ex.Message });
            }
            catch (InvalidOperationException ex)
            {
                return BadRequest(new { message = ex.Message });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while generating credit report: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("{userId}/explain")]
        [Authorize(Policy = "CreditScores.View")]
        public async Task<ActionResult<ScoreExplanationDto>> ExplainScore(int userId)
        {
            try
            {
                var loggedInUser = await User.GetCurrentUserAsync(db);
                if (loggedInUser == null) return Unauthorized();
                if (!await AccessControl.CanViewCreditDataAsync(db, loggedInUser, userId)) return StatusCode(StatusCodes.Status403Forbidden, new { message = AccessControl.ForbiddenMessage });

                var explanation = await explanationService.ExplainScoreAsync(userId);
                return explanation;
            }
            catch (InvalidOperationException ex)
            {
                return NotFound(new { message = ex.Message });
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"An error occurred while explaining credit score: {ex.Message}");
                return StatusCode(StatusCodes.Status500InternalServerError);
            }
        }

        [HttpGet("formula")]
        [Authorize(Policy = "CreditScores.View")]
        public ActionResult GetFormula()
        {
            var formula = new
            {
                Description = "CreditBridge uses a transparent 6-factor weighted rule-based formula on a 0–1000 scale. An ML.NET FastTree regression model, trained on synthetic labels produced by this formula, provides a consistency cross-check (see GET /credit-scores/model-info and GET /credit-scores/{userId}/ml-crosscheck).",
                ScaleMin = 0,
                ScaleMax = 1000,
                Tiers = new[]
                {
                    new { Label = "Excellent",  Min = 800, Max = 1000 },
                    new { Label = "Very Good",  Min = 650, Max = 799 },
                    new { Label = "Good",       Min = 500, Max = 649 },
                    new { Label = "Fair",       Min = 300, Max = 499 },
                    new { Label = "Poor",       Min = 0,   Max = 299 }
                },
                Factors = new[]
                {
                    new
                    {
                        Name = "IncomeStability",
                        Weight = "25%",
                        Formula = "min(IncomeEstimate / 500, 1.0) * 60  +  max(min(SavingsRate, 0.5), 0) * 80",
                        Rationale = "Regular income and a positive savings rate are the strongest predictors of repayment ability."
                    },
                    new
                    {
                        Name = "TransactionFrequency",
                        Weight = "15%",
                        Formula = "min(TransactionsPerWeek / 20.0, 1.0) * 100",
                        Rationale = "Active account usage provides richer data and signals economic engagement."
                    },
                    new
                    {
                        Name = "BalanceHealth",
                        Weight = "20%",
                        Formula = "min(AvgBalance / 1000, 1.0) * 40  +  min(max(MinBalance30d, 0) / 200, 1.0) * 30  +  (30 - min(BalanceVolatility / 500, 1.0) * 30)",
                        Rationale = "Healthy average and minimum balances indicate liquidity and resilience."
                    },
                    new
                    {
                        Name = "SpendingDiscipline",
                        Weight = "15%",
                        Formula = "max(min(SavingsRate, 0.5), 0) * 120  +  min(RecurringExpenseRatio, 1.0) * 40",
                        Rationale = "Regular bill payments and positive savings discipline predict reliable debt service."
                    },
                    new
                    {
                        Name = "AccountActivity",
                        Weight = "10%",
                        Formula = "min(UniqueReceiversCount / 20, 1.0) * 60  +  min(WeekendTransactionRatio / 0.3, 1.0) * 40",
                        Rationale = "Payment diversity and consistent usage patterns indicate genuine financial activity."
                    },
                    new
                    {
                        Name = "RiskIndicators",
                        Weight = "15%",
                        Formula = "100 - min(OverdraftEvents * 10, 40) - min(RapidSpendingEvents * 8, 30) - (30 if HasGamblingTransactions)",
                        Rationale = "Overdrafts, impulsive spending, and gambling activity are direct delinquency risk signals."
                    }
                },
                Aggregation = "FinalScore = round((IS*0.25 + TF*0.15 + BH*0.20 + SD*0.15 + AA*0.10 + RI*0.15) * 10), clamped to [0, 1000]",
                DataWindow = "All non-deleted transactions on record (no artificial cutoff; recency is implicit via balance and income calculations)"
            };

            return Ok(formula);
        }
    }
}
