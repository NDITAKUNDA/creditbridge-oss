using creditbridgebackend.DataContracts.CreditScore;
using creditbridgebackend.Models;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Services
{
    /// <summary>
    /// Translates the numeric credit score factors into plain-English narratives
    /// that a non-technical user (or a lender) can read and act on.
    ///
    /// The language is intentionally simple — a reading age of ~12 is the target.
    /// Each factor explanation follows the structure:
    ///   "We looked at X. We found Y. This means Z."
    /// </summary>
    public class ScoreExplanationService : IScoreExplanationService
    {
        private readonly dbContext db;
        private readonly ICreditScoringService scoring;
        private readonly ITransactionAnalysisService analysis;

        public ScoreExplanationService(dbContext _db, ICreditScoringService _scoring, ITransactionAnalysisService _analysis)
        {
            db = _db;
            scoring = _scoring;
            analysis = _analysis;
        }

        public async Task<ScoreExplanationDto> ExplainScoreAsync(int userId)
        {
            var currentScore = await scoring.GetCurrentScoreAsync(userId);
            if (currentScore == null)
                throw new InvalidOperationException("No active credit score found. Please calculate a score first.");

            // Pull the saved factor values so our explanations match exactly what was used
            var factors = currentScore.CreditScoreFactors?
                .OrderByDescending(f => f.Value)
                .ToList() ?? new List<CreditScoreFactor>();

            // Also re-extract features so we can reference actual numbers in the narrative
            var features = await analysis.ExtractFeaturesAsync(userId);

            var tier = GetTier(currentScore.Score);
            var headline = $"Your CreditBridge score is {currentScore.Score} — {tier}";

            var summary = BuildSummary(currentScore.Score, tier, features);

            var factorExplanations = factors.Select(f => ExplainFactor(f, features)).ToList();

            var topActions = BuildTopActions(factors, features);

            return new ScoreExplanationDto
            {
                Headline = headline,
                Summary = summary,
                Factors = factorExplanations,
                TopActions = topActions,
                Tier = tier,
                Score = currentScore.Score,
                CalculatedAt = currentScore.CalculatedAt
            };
        }

        private static string BuildSummary(int score, string tier, Classes.UserFinancialFeatures f)
        {
            var opener = score switch
            {
                >= 800 => "You have an excellent credit profile. Lenders are likely to view you very favourably.",
                >= 650 => "You have a strong credit profile with a few areas that could be improved.",
                >= 500 => "Your credit profile is good, but there is meaningful room for improvement.",
                >= 300 => "Your credit profile is fair. There are several things you can do right now to raise your score.",
                _ => "Your credit profile needs attention. The good news is that consistent, small changes will raise your score quickly."
            };

            var incomeNote = f.IncomeEstimate > 0
                ? $" Your estimated monthly income is ${f.IncomeEstimate:F0}."
                : " We could not detect regular income in your transaction history.";

            var savingsNote = f.SavingsRate > 0
                ? $" You are currently saving about {f.SavingsRate:P0} of your income — {(f.SavingsRate >= 0.2m ? "well done" : "try to grow this over time")}."
                : " We did not detect any net savings. Keeping some money in your account after expenses makes a big difference.";

            return opener + incomeNote + savingsNote;
        }

        private static FactorExplanationDto ExplainFactor(CreditScoreFactor factor, Classes.UserFinancialFeatures f)
        {
            return factor.FactorName switch
            {
                "IncomeStability" => ExplainIncomeStability(factor, f),
                "TransactionFrequency" => ExplainTransactionFrequency(factor, f),
                "BalanceHealth" => ExplainBalanceHealth(factor, f),
                "SpendingDiscipline" => ExplainSpendingDiscipline(factor, f),
                "AccountActivity" => ExplainAccountActivity(factor, f),
                "RiskIndicators" => ExplainRiskIndicators(factor, f),
                _ => new FactorExplanationDto
                {
                    FactorKey = factor.FactorName,
                    Title = factor.FactorName,
                    Narrative = factor.Description ?? string.Empty,
                    Score = factor.Value,
                    Weight = FormatWeight(factor.Weight),
                    Impact = ScoreToImpact(factor.Value),
                    ActionTip = "Keep building your transaction history to improve this factor."
                }
            };
        }

        private static FactorExplanationDto ExplainIncomeStability(CreditScoreFactor f, Classes.UserFinancialFeatures feat)
        {
            string narrative;
            string action;

            if (feat.IncomeEstimate <= 0)
            {
                narrative = "We looked at all the money coming into your mobile wallet. We could not find clear, regular income — most of your incoming transfers appear to be one-off or irregular. Lenders want to see consistent income because it shows you can make regular repayments.";
                action = "Make sure your salary or regular payments come through your registered mobile money account so they appear in your transaction history.";
            }
            else if (feat.SavingsRate < 0.05m)
            {
                narrative = $"You receive about ${feat.IncomeEstimate:F0} each month. However, almost all of it is being spent — your savings rate is only {feat.SavingsRate:P0}. Lenders prefer to see that you keep some money aside after paying expenses.";
                action = "Try to save at least 10% of your monthly income. Even small, regular savings make a large positive difference to this score.";
            }
            else
            {
                narrative = $"You receive about ${feat.IncomeEstimate:F0} each month and you are saving {feat.SavingsRate:P0} of that. This shows lenders that your income is stable and that you are living within your means — a strong positive signal.";
                action = "Keep up the consistent income flow. If you can grow your savings rate to 20% or more, this score will improve further.";
            }

            return new FactorExplanationDto
            {
                FactorKey = "IncomeStability",
                Title = "Income Stability",
                Narrative = narrative,
                Score = f.Value,
                Weight = FormatWeight(f.Weight),
                Impact = ScoreToImpact(f.Value),
                ActionTip = action
            };
        }

        private static FactorExplanationDto ExplainTransactionFrequency(CreditScoreFactor f, Classes.UserFinancialFeatures feat)
        {
            string narrative;
            string action;

            var perWeek = Math.Round(feat.TransactionsPerWeek, 1);

            if (perWeek < 2)
            {
                narrative = $"We counted how often you use your mobile money account. On average you make only {perWeek} transactions per week. A thin transaction history makes it hard for lenders to assess your financial behaviour — they have very little data to go on.";
                action = "Use your mobile money account for everyday purchases: groceries, airtime, transport. Each transaction builds your profile.";
            }
            else if (perWeek < 7)
            {
                narrative = $"You make about {perWeek} transactions per week. This is a reasonable level of activity, but increasing it further would give lenders a richer picture of your financial habits.";
                action = "Try to conduct at least one transaction per day — even a small airtime purchase counts.";
            }
            else
            {
                narrative = $"You make about {perWeek} transactions per week — an active and consistent level of engagement. This gives lenders a clear, data-rich view of your financial behaviour.";
                action = "Continue using your mobile money account regularly. Consistency over time is what counts most.";
            }

            return new FactorExplanationDto
            {
                FactorKey = "TransactionFrequency",
                Title = "Transaction Frequency",
                Narrative = narrative,
                Score = f.Value,
                Weight = FormatWeight(f.Weight),
                Impact = ScoreToImpact(f.Value),
                ActionTip = action
            };
        }

        private static FactorExplanationDto ExplainBalanceHealth(CreditScoreFactor f, Classes.UserFinancialFeatures feat)
        {
            string narrative;
            string action;

            if (feat.MinBalanceLast30Days < 0.5m)
            {
                narrative = $"We looked at your account balance over the past 30 days. At least once your balance fell below $0.50 — effectively zero. Running out of money, even briefly, signals financial stress to lenders and suggests you may struggle to meet repayments.";
                action = "Aim to keep a minimum buffer of at least $5–$10 in your account at all times. This alone can significantly boost your Balance Health score.";
            }
            else if (feat.AvgBalance < 10m)
            {
                narrative = $"Your average balance is ${feat.AvgBalance:F2}. While you have avoided running empty, lenders generally prefer to see a healthy average balance that shows you are not spending everything as soon as it arrives.";
                action = "After each income payment, transfer a small fixed amount to savings before spending. Even $5 per week adds up.";
            }
            else
            {
                narrative = $"Your average balance is ${feat.AvgBalance:F2} and you have maintained a minimum of ${feat.MinBalanceLast30Days:F2} over the past 30 days. This indicates solid financial discipline and reassures lenders that you manage your money well.";
                action = "Maintain this buffer. If your balance volatility is high (large swings), try to smooth out big withdrawals into smaller, regular ones.";
            }

            return new FactorExplanationDto
            {
                FactorKey = "BalanceHealth",
                Title = "Balance Health",
                Narrative = narrative,
                Score = f.Value,
                Weight = FormatWeight(f.Weight),
                Impact = ScoreToImpact(f.Value),
                ActionTip = action
            };
        }

        private static FactorExplanationDto ExplainSpendingDiscipline(CreditScoreFactor f, Classes.UserFinancialFeatures feat)
        {
            string narrative;
            string action;

            bool goodSavings = feat.SavingsRate >= 0.15m;
            bool goodRecurring = feat.RecurringExpenseRatio >= 0.3m;

            if (!goodSavings && !goodRecurring)
            {
                narrative = "We examined how disciplined your spending is. Your savings rate is low and we detected few regular, predictable expenses (such as rent, utilities, or subscriptions). Lenders value predictability — they want to see that you pay fixed commitments reliably.";
                action = "Start paying at least one bill consistently through your mobile account (e.g., electricity or internet). Mark it as a monthly commitment. This builds a track record of disciplined spending.";
            }
            else if (!goodSavings)
            {
                narrative = $"You pay recurring expenses reliably ({feat.RecurringExpenseRatio:P0} of your outflows are regular commitments — great). However, your savings rate of {feat.SavingsRate:P0} is on the low side. Lenders want to see that you have money left after meeting your obligations.";
                action = "After paying your recurring bills, set aside a small fixed savings amount before spending on discretionary items.";
            }
            else
            {
                narrative = $"You save {feat.SavingsRate:P0} of your income and {feat.RecurringExpenseRatio:P0} of your expenses are regular, predictable commitments. This is a strong signal of financial discipline — exactly what lenders look for when deciding whether to extend credit.";
                action = "Maintain this pattern. Gradually increasing both your savings rate and the proportion of scheduled expenses will continue to improve this factor.";
            }

            return new FactorExplanationDto
            {
                FactorKey = "SpendingDiscipline",
                Title = "Spending Discipline",
                Narrative = narrative,
                Score = f.Value,
                Weight = FormatWeight(f.Weight),
                Impact = ScoreToImpact(f.Value),
                ActionTip = action
            };
        }

        private static FactorExplanationDto ExplainAccountActivity(CreditScoreFactor f, Classes.UserFinancialFeatures feat)
        {
            string narrative;
            string action;

            if (feat.UniqueReceiversCount < 3)
            {
                narrative = "We looked at the variety of people and businesses you pay. You have sent money to very few different recipients. A diverse payment network suggests you are an active participant in the economy, which builds lender confidence.";
                action = "Use your mobile money account to pay different merchants — shops, pharmacies, transport — rather than always withdrawing cash. Each new recipient enriches your profile.";
            }
            else
            {
                narrative = $"You have sent money to {feat.UniqueReceiversCount} different recipients. This variety shows lenders that you are an active member of the financial ecosystem — paying suppliers, merchants, and individuals across different contexts.";
                action = "Continue diversifying where you spend. Consistent weekend activity (such as paying for weekend meals or services) is also counted and signals healthy, regular financial engagement.";
            }

            return new FactorExplanationDto
            {
                FactorKey = "AccountActivity",
                Title = "Account Activity",
                Narrative = narrative,
                Score = f.Value,
                Weight = FormatWeight(f.Weight),
                Impact = ScoreToImpact(f.Value),
                ActionTip = action
            };
        }

        private static FactorExplanationDto ExplainRiskIndicators(CreditScoreFactor f, Classes.UserFinancialFeatures feat)
        {
            var issues = new List<string>();
            var actions = new List<string>();

            if (feat.OverdraftLikeEvents > 0)
            {
                issues.Add($"your balance hit zero (or near zero) {feat.OverdraftLikeEvents} time(s)");
                actions.Add("Keep a small cash buffer in your account at all times to avoid zero-balance events.");
            }

            if (feat.RapidSpendingEvents > 0)
            {
                issues.Add($"you made multiple outgoing payments in rapid succession {feat.RapidSpendingEvents} time(s) — a pattern sometimes associated with impulsive or stress-driven spending");
                actions.Add("Space out large purchases over a few days rather than making several in one go.");
            }

            if (feat.HasGamblingTransactions)
            {
                issues.Add("at least one transaction was linked to gambling or betting activities");
                actions.Add("Avoid gambling-related transactions through your mobile money account, as they are a significant negative risk signal for lenders.");
            }

            string narrative;
            string action;

            if (issues.Count == 0)
            {
                narrative = "We checked your transaction history for financial stress signals — such as running out of money, rapid panic spending, or gambling. We found none. This is a positive indicator that you manage financial pressure well.";
                action = "Continue your responsible financial behaviour. Avoiding these risk events keeps this score high.";
            }
            else
            {
                narrative = $"We found some risk signals in your history: {string.Join("; ", issues)}. Each of these patterns raises a concern for lenders about your ability to manage debt responsibly.";
                action = actions.First();
            }

            return new FactorExplanationDto
            {
                FactorKey = "RiskIndicators",
                Title = "Risk Indicators",
                Narrative = narrative,
                Score = f.Value,
                Weight = FormatWeight(f.Weight),
                Impact = ScoreToImpact(f.Value),
                ActionTip = action
            };
        }

        private static List<string> BuildTopActions(List<CreditScoreFactor> factors, Classes.UserFinancialFeatures f)
        {
            var actions = new List<string>();

            var weakest = factors.OrderBy(fac => fac.Value).Take(3).ToList();

            foreach (var factor in weakest)
            {
                var explanation = ExplainFactor(factor, f);
                actions.Add($"{explanation.Title}: {explanation.ActionTip}");
            }

            return actions;
        }

        private static string GetTier(int score) => score switch
        {
            >= 800 => "Excellent",
            >= 650 => "Very Good",
            >= 500 => "Good",
            >= 300 => "Fair",
            _ => "Poor"
        };

        private static string ScoreToImpact(decimal value) => value switch
        {
            >= 70 => "positive",
            >= 40 => "neutral",
            _ => "negative"
        };

        private static string FormatWeight(decimal weight) => $"{(int)Math.Round(weight * 100)}%";
    }
}
