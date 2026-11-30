using creditbridgebackend.Classes;
using Microsoft.ML;
using Microsoft.ML.Data;

namespace creditbridgebackend.Services
{
    public class MLCreditScoringService : IMLCreditScoringService
    {
        private readonly MLContext mlContext;
        private ITransformer? model;
        private readonly object _lock = new();

        public bool IsModelTrained => model != null;

        public MLCreditScoringService()
        {
            mlContext = new MLContext(seed: 42);
            var trainingData = GenerateSyntheticTrainingData(2000);
            Train(trainingData);
        }

        public float PredictScore(UserFinancialFeatures features)
        {
            lock (_lock)
            {
                if (model == null) throw new InvalidOperationException("ML model is not trained.");

                var engine = mlContext.Model
                    .CreatePredictionEngine<CreditScoreMLInput, CreditScoreMLPrediction>(model);

                var prediction = engine.Predict(MapToInput(features));
                return Math.Clamp(prediction.PredictedScore, 0f, 1000f);
            }
        }

        private void Train(IEnumerable<CreditScoreMLInput> data)
        {
            var dataView = mlContext.Data.LoadFromEnumerable(data);

            var pipeline = mlContext.Transforms.Concatenate("Features",
                    nameof(CreditScoreMLInput.TransactionsPerWeek),
                    nameof(CreditScoreMLInput.WeekendTransactionRatio),
                    nameof(CreditScoreMLInput.TimeBetweenTransactionsStdDev),
                    nameof(CreditScoreMLInput.AvgTransactionAmount),
                    nameof(CreditScoreMLInput.TransactionAmountStdDev),
                    nameof(CreditScoreMLInput.LargeTransactionRatio),
                    nameof(CreditScoreMLInput.MinBalanceLast30Days),
                    nameof(CreditScoreMLInput.BalanceVolatility),
                    nameof(CreditScoreMLInput.AvgBalance),
                    nameof(CreditScoreMLInput.UniqueReceiversCount),
                    nameof(CreditScoreMLInput.IncomeEstimate),
                    nameof(CreditScoreMLInput.SavingsRate),
                    nameof(CreditScoreMLInput.RecurringExpenseRatio),
                    nameof(CreditScoreMLInput.OverdraftLikeEvents),
                    nameof(CreditScoreMLInput.RapidSpendingEvents),
                    nameof(CreditScoreMLInput.HasGamblingTransactions))
                .Append(mlContext.Regression.Trainers.FastTree(labelColumnName: "Label", featureColumnName: "Features", numberOfTrees: 100, numberOfLeaves: 20, minimumExampleCountPerLeaf: 5, learningRate: 0.1));

            lock (_lock)
            {
                model = pipeline.Fit(dataView);
            }
        }

        private static IEnumerable<CreditScoreMLInput> GenerateSyntheticTrainingData(int count)
        {
            var rng = new Random(42);
            var samples = new List<CreditScoreMLInput>(count);

            for (int i = 0; i < count; i++)
            {
                var input = new CreditScoreMLInput
                {
                    TransactionsPerWeek = (float)(rng.NextDouble() * 30),
                    WeekendTransactionRatio = (float)rng.NextDouble(),
                    TimeBetweenTransactionsStdDev = (float)(rng.NextDouble() * 72),
                    AvgTransactionAmount = (float)(rng.NextDouble() * 500),
                    TransactionAmountStdDev = (float)(rng.NextDouble() * 300),
                    LargeTransactionRatio = (float)rng.NextDouble(),
                    MinBalanceLast30Days = (float)(rng.NextDouble() * 600 - 50),
                    BalanceVolatility = (float)(rng.NextDouble() * 800),
                    AvgBalance = (float)(rng.NextDouble() * 1500),
                    UniqueReceiversCount = rng.Next(0, 50),
                    IncomeEstimate = (float)(rng.NextDouble() * 800),
                    SavingsRate = (float)(rng.NextDouble() * 0.8 - 0.1),
                    RecurringExpenseRatio = (float)rng.NextDouble(),
                    OverdraftLikeEvents = rng.Next(0, 10),
                    RapidSpendingEvents = rng.Next(0, 8),
                    HasGamblingTransactions = rng.NextDouble() < 0.1 ? 1f : 0f
                };

                input.Label = ComputeRuleBasedScore(input);
                samples.Add(input);
            }

            return samples;
        }

        private static float ComputeRuleBasedScore(CreditScoreMLInput f)
        {
            double income = Math.Min(f.IncomeEstimate / 500.0, 1.0) * 60.0
                          + Math.Max(Math.Min(f.SavingsRate, 0.5f), 0) * 80.0;
            income = Math.Min(income, 100.0);

            double txFreq = Math.Min(f.TransactionsPerWeek / 20.0, 1.0) * 100.0;

            double avgB = Math.Min(f.AvgBalance / 1000.0, 1.0) * 40.0;
            double minB = Math.Min(Math.Max(f.MinBalanceLast30Days, 0) / 200.0, 1.0) * 30.0;
            double volP = Math.Min(f.BalanceVolatility / 500.0, 1.0) * 30.0;
            double balance = Math.Min(avgB + minB + (30.0 - volP), 100.0);

            double savS = Math.Max(Math.Min(f.SavingsRate, 0.5f), 0) * 120.0;
            double recS = Math.Min(f.RecurringExpenseRatio, 1.0f) * 40.0;
            double spending = Math.Min(savS + recS, 100.0);

            double divS = Math.Min(f.UniqueReceiversCount / 20.0, 1.0) * 60.0;
            double wkdS = Math.Min(f.WeekendTransactionRatio / 0.3, 1.0) * 40.0;
            double activity = Math.Min(divS + wkdS, 100.0);

            double risk = 100.0;
            risk -= Math.Min(f.OverdraftLikeEvents * 10.0, 40.0);
            risk -= Math.Min(f.RapidSpendingEvents * 8.0, 30.0);
            if (f.HasGamblingTransactions > 0.5f) risk -= 30.0;
            risk = Math.Max(risk, 0);

            double total = (income * 0.25 + txFreq * 0.15 + balance * 0.20
                          + spending * 0.15 + activity * 0.10 + risk * 0.15) * 10.0;

            return (float)Math.Clamp(total, 0, 1000);
        }

        private static CreditScoreMLInput MapToInput(UserFinancialFeatures f) => new()
        {
            TransactionsPerWeek = (float)f.TransactionsPerWeek,
            WeekendTransactionRatio = (float)f.WeekendTransactionRatio,
            TimeBetweenTransactionsStdDev = (float)f.TimeBetweenTransactionsStdDev,
            AvgTransactionAmount = (float)f.AvgTransactionAmount,
            TransactionAmountStdDev = (float)f.TransactionAmountStdDev,
            LargeTransactionRatio = (float)f.LargeTransactionRatio,
            MinBalanceLast30Days = (float)f.MinBalanceLast30Days,
            BalanceVolatility = (float)f.BalanceVolatility,
            AvgBalance = (float)f.AvgBalance,
            UniqueReceiversCount = f.UniqueReceiversCount,
            IncomeEstimate = (float)f.IncomeEstimate,
            SavingsRate = (float)f.SavingsRate,
            RecurringExpenseRatio = (float)f.RecurringExpenseRatio,
            OverdraftLikeEvents = f.OverdraftLikeEvents,
            RapidSpendingEvents = f.RapidSpendingEvents,
            HasGamblingTransactions = f.HasGamblingTransactions ? 1f : 0f
        };

        public class CreditScoreMLInput
        {
            public float TransactionsPerWeek { get; set; }
            public float WeekendTransactionRatio { get; set; }
            public float TimeBetweenTransactionsStdDev { get; set; }
            public float AvgTransactionAmount { get; set; }
            public float TransactionAmountStdDev { get; set; }
            public float LargeTransactionRatio { get; set; }
            public float MinBalanceLast30Days { get; set; }
            public float BalanceVolatility { get; set; }
            public float AvgBalance { get; set; }
            public float UniqueReceiversCount { get; set; }
            public float IncomeEstimate { get; set; }
            public float SavingsRate { get; set; }
            public float RecurringExpenseRatio { get; set; }
            public float OverdraftLikeEvents { get; set; }
            public float RapidSpendingEvents { get; set; }
            public float HasGamblingTransactions { get; set; }
            public float Label { get; set; }
        }

        public class CreditScoreMLPrediction
        {
            [ColumnName("Score")]
            public float PredictedScore { get; set; }
        }
    }
}
