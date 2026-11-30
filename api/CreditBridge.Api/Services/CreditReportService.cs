using creditbridgebackend.Models;
using Microsoft.EntityFrameworkCore;
using QuestPDF.Fluent;
using QuestPDF.Helpers;
using QuestPDF.Infrastructure;

namespace creditbridgebackend.Services
{
    public class CreditReportService : ICreditReportService
    {
        private readonly dbContext _db;
        private readonly ICreditScoringService _scoringService;
        private readonly ITransactionAnalysisService _transactionAnalysis;

        public CreditReportService(dbContext db, ICreditScoringService scoringService, ITransactionAnalysisService transactionAnalysis)
        {
            _db = db;
            _scoringService = scoringService;
            _transactionAnalysis = transactionAnalysis;
        }

        public async Task<byte[]> GenerateReportAsync(int userId)
        {
            var user = await _db.Users
                .Include(u => u.Role)
                .AsNoTracking()
                .FirstOrDefaultAsync(u => u.Id == userId && !u.IsDeleted)
                ?? throw new ArgumentException("User not found.");

            var creditScore = await _scoringService.GetCurrentScoreAsync(userId);
            if (creditScore == null)
                throw new InvalidOperationException("No active credit score found. Please calculate a score first.");

            var features = await _transactionAnalysis.ExtractFeaturesAsync(userId);

            var currencies = await _db.Currencies
                .Where(c => c.IsActive && !c.IsDeleted)
                .AsNoTracking()
                .ToListAsync();

            var recommendedAmount = CalculateRecommendedBorrowAmount(creditScore.Score, features);
            var scoreTier = GetScoreTier(creditScore.Score);
            var riskLevel = GetRiskLevel(creditScore.Score);

            var document = Document.Create(container =>
            {
                container.Page(page =>
                {
                    page.Size(PageSizes.A4);
                    page.MarginTop(40);
                    page.MarginBottom(40);
                    page.MarginHorizontal(50);
                    page.DefaultTextStyle(x => x.FontSize(10));

                    page.Header().Element(c => ComposeHeader(c));
                    page.Content().Element(c => ComposeContent(c, user, creditScore, features, currencies, recommendedAmount, scoreTier, riskLevel));
                    page.Footer().Element(c => ComposeFooter(c));
                });
            });

            return document.GeneratePdf();
        }

        private static decimal CalculateRecommendedBorrowAmount(int score, Classes.UserFinancialFeatures features)
        {
            double multiplier = score switch
            {
                < 300 => 0,
                < 500 => 1.0,
                < 650 => 2.0,
                < 800 => 3.0,
                _ => 5.0
            };

            var baseAmount = (double)features.IncomeEstimate * multiplier;

            // Penalty if savings rate is very low
            if (features.SavingsRate < 0.1m && multiplier > 0)
                baseAmount *= 0.7;

            return Math.Max((decimal)Math.Round(baseAmount, 2), 0);
        }

        private static string GetScoreTier(int score) => score switch
        {
            < 300 => "Poor",
            < 500 => "Fair",
            < 650 => "Good",
            < 800 => "Very Good",
            _ => "Excellent"
        };

        private static string GetRiskLevel(int score) => score switch
        {
            < 300 => "High Risk",
            < 500 => "Moderate Risk",
            < 650 => "Low-Moderate Risk",
            < 800 => "Low Risk",
            _ => "Very Low Risk"
        };

        private static string GetScoreTierColor(int score) => score switch
        {
            < 300 => "#DC2626",
            < 500 => "#F59E0B",
            < 650 => "#3B82F6",
            < 800 => "#10B981",
            _ => "#059669"
        };

        private static void ComposeHeader(IContainer container)
        {
            container.Row(row =>
            {
                row.RelativeItem().Column(col =>
                {
                    col.Item().Text("CreditBridge").Bold().FontSize(22).FontColor("#1E40AF");
                    col.Item().Text("Alternative Credit Scoring System").FontSize(9).FontColor("#6B7280");
                });

                row.ConstantItem(150).AlignRight().Column(col =>
                {
                    col.Item().AlignRight().Text("CREDIT REPORT").Bold().FontSize(12).FontColor("#1E40AF");
                    col.Item().AlignRight().Text($"Generated: {DateTime.Now:dd MMM yyyy}").FontSize(8).FontColor("#6B7280");
                    col.Item().AlignRight().Text("CONFIDENTIAL").Bold().FontSize(8).FontColor("#DC2626");
                });
            });
        }

        private static void ComposeContent(
            IContainer container,
            User user,
            CreditScore creditScore,
            Classes.UserFinancialFeatures features,
            List<Currency> currencies,
            decimal recommendedAmount,
            string scoreTier,
            string riskLevel)
        {
            container.PaddingTop(20).Column(col =>
            {
                col.Spacing(15);

                // User Information Section
                col.Item().Element(c => ComposeUserInfo(c, user));

                // Credit Score Section
                col.Item().Element(c => ComposeCreditScore(c, creditScore, scoreTier, riskLevel));

                // Score Factors Table
                col.Item().Element(c => ComposeFactorsTable(c, creditScore));

                // Financial Summary
                col.Item().Element(c => ComposeFinancialSummary(c, features));

                // Borrowing Recommendation
                col.Item().Element(c => ComposeBorrowingRecommendation(c, creditScore.Score, currencies, recommendedAmount, scoreTier, riskLevel));

                // Disclaimer
                col.Item().PaddingTop(10).Border(0.5f).BorderColor("#E5E7EB").Padding(10).Column(disc =>
                {
                    disc.Item().Text("Disclaimer").Bold().FontSize(8).FontColor("#6B7280");
                    disc.Item().Text("This credit report is generated based on mobile money transaction analysis and is intended as an alternative credit assessment tool. " +
                        "The recommended borrowing amount is a guideline and does not constitute a loan offer or guarantee. " +
                        "Lending decisions should consider additional factors beyond this report. " +
                        "CreditBridge is a product of the University of Zimbabwe, Department of Computer Science.")
                        .FontSize(7).FontColor("#9CA3AF");
                });
            });
        }

        private static void ComposeUserInfo(IContainer container, User user)
        {
            container.Column(col =>
            {
                col.Item().Background("#F0F4FF").Padding(10).Column(section =>
                {
                    section.Item().Text("CUSTOMER INFORMATION").Bold().FontSize(11).FontColor("#1E40AF");
                    section.Item().PaddingTop(8).Row(row =>
                    {
                        row.RelativeItem().Column(left =>
                        {
                            left.Item().Text(t => { t.Span("Name: ").SemiBold(); t.Span($"{user.FirstName} {user.LastName}"); });
                            left.Item().Text(t => { t.Span("Email: ").SemiBold(); t.Span(user.Email ?? "N/A"); });
                            left.Item().Text(t => { t.Span("Phone: ").SemiBold(); t.Span(user.Phone); });
                        });

                        row.RelativeItem().Column(right =>
                        {
                            right.Item().Text(t => { t.Span("Province: ").SemiBold(); t.Span(user.Province ?? "N/A"); });
                            right.Item().Text(t => { t.Span("District: ").SemiBold(); t.Span(user.District ?? "N/A"); });
                            right.Item().Text(t => { t.Span("Member Since: ").SemiBold(); t.Span(user.CreatedDate.ToString("dd MMM yyyy")); });
                        });
                    });
                });
            });
        }

        private static void ComposeCreditScore(IContainer container, CreditScore creditScore, string scoreTier, string riskLevel)
        {
            var tierColor = GetScoreTierColor(creditScore.Score);

            container.Column(col =>
            {
                col.Item().Background("#F9FAFB").Padding(10).Column(section =>
                {
                    section.Item().Text("CREDIT SCORE").Bold().FontSize(11).FontColor("#1E40AF");
                    section.Item().PaddingTop(8).Row(row =>
                    {
                        row.RelativeItem().Column(left =>
                        {
                            left.Item().Text($"{creditScore.Score}").Bold().FontSize(36).FontColor(tierColor);
                            left.Item().Text("out of 1000").FontSize(10).FontColor("#6B7280");
                        });

                        row.RelativeItem().Column(right =>
                        {
                            right.Item().Text(t => { t.Span("Tier: ").SemiBold(); t.Span(scoreTier).Bold().FontColor(tierColor); });
                            right.Item().Text(t => { t.Span("Risk Level: ").SemiBold(); t.Span(riskLevel); });
                            right.Item().Text(t => { t.Span("Calculated: ").SemiBold(); t.Span(creditScore.CalculatedAt.ToString("dd MMM yyyy HH:mm")); });
                            right.Item().Text(t => { t.Span("Expires: ").SemiBold(); t.Span(creditScore.ExpiresAt.ToString("dd MMM yyyy")); });
                            right.Item().Text(t => { t.Span("Version: ").SemiBold(); t.Span($"v{creditScore.Version}"); });
                        });
                    });
                });
            });
        }

        private static void ComposeFactorsTable(IContainer container, CreditScore creditScore)
        {
            container.Column(col =>
            {
                col.Item().Text("SCORE BREAKDOWN").Bold().FontSize(11).FontColor("#1E40AF");
                col.Item().PaddingTop(5).Table(table =>
                {
                    table.ColumnsDefinition(columns =>
                    {
                        columns.RelativeColumn(2);
                        columns.RelativeColumn(1);
                        columns.RelativeColumn(1);
                        columns.RelativeColumn(4);
                    });

                    // Header
                    table.Header(header =>
                    {
                        header.Cell().Background("#1E40AF").Padding(5).Text("Factor").Bold().FontSize(9).FontColor(Colors.White);
                        header.Cell().Background("#1E40AF").Padding(5).Text("Weight").Bold().FontSize(9).FontColor(Colors.White);
                        header.Cell().Background("#1E40AF").Padding(5).Text("Score").Bold().FontSize(9).FontColor(Colors.White);
                        header.Cell().Background("#1E40AF").Padding(5).Text("Description").Bold().FontSize(9).FontColor(Colors.White);
                    });

                    if (creditScore.CreditScoreFactors != null)
                    {
                        var isAlt = false;
                        foreach (var factor in creditScore.CreditScoreFactors)
                        {
                            var bg = isAlt ? "#F9FAFB" : "#FFFFFF";

                            table.Cell().Background(bg).Padding(5).Text(factor.FactorName).FontSize(9);
                            table.Cell().Background(bg).Padding(5).Text($"{factor.Weight:P0}").FontSize(9);
                            table.Cell().Background(bg).Padding(5).Text($"{factor.Value:F1}/100").FontSize(9);
                            table.Cell().Background(bg).Padding(5).Text(factor.Description ?? "").FontSize(8);

                            isAlt = !isAlt;
                        }
                    }
                });
            });
        }

        private static void ComposeFinancialSummary(IContainer container, Classes.UserFinancialFeatures features)
        {
            container.Column(col =>
            {
                col.Item().Background("#F0FDF4").Padding(10).Column(section =>
                {
                    section.Item().Text("FINANCIAL SUMMARY").Bold().FontSize(11).FontColor("#1E40AF");
                    section.Item().PaddingTop(8).Row(row =>
                    {
                        row.RelativeItem().Column(left =>
                        {
                            left.Item().Text(t => { t.Span("Est. Monthly Income: ").SemiBold(); t.Span($"${features.IncomeEstimate:F2}"); });
                            left.Item().Text(t => { t.Span("Savings Rate: ").SemiBold(); t.Span($"{features.SavingsRate:P1}"); });
                            left.Item().Text(t => { t.Span("Avg Balance: ").SemiBold(); t.Span($"${features.AvgBalance:F2}"); });
                        });

                        row.RelativeItem().Column(right =>
                        {
                            right.Item().Text(t => { t.Span("Transactions/Week: ").SemiBold(); t.Span($"{features.TransactionsPerWeek:F1}"); });
                            right.Item().Text(t => { t.Span("Unique Recipients: ").SemiBold(); t.Span($"{features.UniqueReceiversCount}"); });
                            right.Item().Text(t => { t.Span("Recurring Expense Ratio: ").SemiBold(); t.Span($"{features.RecurringExpenseRatio:P1}"); });
                        });
                    });
                });
            });
        }

        private static void ComposeBorrowingRecommendation(
            IContainer container,
            int score,
            List<Currency> currencies,
            decimal recommendedAmount,
            string scoreTier,
            string riskLevel)
        {
            container.Column(col =>
            {
                col.Item().Background("#FEF3C7").Border(1).BorderColor("#F59E0B").Padding(12).Column(section =>
                {
                    section.Item().Text("BORROWING RECOMMENDATION").Bold().FontSize(12).FontColor("#92400E");

                    section.Item().PaddingTop(8).Column(body =>
                    {
                        if (score < 300)
                        {
                            body.Item().Text("Based on the current credit score, borrowing is not recommended at this time.")
                                .FontSize(10).FontColor("#DC2626").SemiBold();
                            body.Item().PaddingTop(4).Text("Suggestions: Build transaction history, maintain consistent income, and improve savings rate to qualify for credit.")
                                .FontSize(9).FontColor("#6B7280");
                        }
                        else
                        {
                            body.Item().Text($"Credit Tier: {scoreTier} ({score}/1000) — {riskLevel}")
                                .FontSize(10).SemiBold();

                            body.Item().PaddingTop(8).Text("Recommended Maximum Borrowing Amount:").SemiBold().FontSize(10);

                            body.Item().PaddingTop(4).Table(table =>
                            {
                                table.ColumnsDefinition(columns =>
                                {
                                    columns.RelativeColumn(2);
                                    columns.RelativeColumn(3);
                                });

                                table.Header(header =>
                                {
                                    header.Cell().Background("#92400E").Padding(5).Text("Currency").Bold().FontSize(9).FontColor(Colors.White);
                                    header.Cell().Background("#92400E").Padding(5).Text("Recommended Amount").Bold().FontSize(9).FontColor(Colors.White);
                                });

                                foreach (var currency in currencies)
                                {
                                    table.Cell().Padding(5).Text($"{currency.Name} ({currency.Code})").FontSize(10);
                                    table.Cell().Padding(5).Text($"{currency.Code}{recommendedAmount:N2}").Bold().FontSize(10).FontColor("#059669");
                                }
                            });

                            body.Item().PaddingTop(8).Text(
                                $"This recommendation is based on an estimated monthly income of ${recommendedAmount / (decimal)(score < 500 ? 1.0 : score < 650 ? 2.0 : score < 800 ? 3.0 : 5.0):N2} " +
                                $"and a credit score of {score}/1000.")
                                .FontSize(8).FontColor("#6B7280");
                        }
                    });
                });
            });
        }

        private static void ComposeFooter(IContainer container)
        {
            container.Row(row =>
            {
                row.RelativeItem().Column(col =>
                {
                    col.Item().Text("CreditBridge - Alternative Credit Scoring System").FontSize(7).FontColor("#9CA3AF");
                    col.Item().Text("University of Zimbabwe, Department of Computer Science").FontSize(7).FontColor("#9CA3AF");
                });

                row.ConstantItem(150).AlignRight().Column(col =>
                {
                    col.Item().AlignRight().Text(t =>
                    {
                        t.Span("Page ").FontSize(7).FontColor("#9CA3AF");
                        t.CurrentPageNumber().FontSize(7).FontColor("#9CA3AF");
                        t.Span(" of ").FontSize(7).FontColor("#9CA3AF");
                        t.TotalPages().FontSize(7).FontColor("#9CA3AF");
                    });
                    col.Item().AlignRight().Text($"{DateTime.Now:dd MMM yyyy HH:mm:ss}").FontSize(7).FontColor("#9CA3AF");
                });
            });
        }
    }
}
