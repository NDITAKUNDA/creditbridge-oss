using creditbridgebackend.Classes;
using Microsoft.ML;
using Microsoft.ML.Data;

namespace creditbridgebackend.Services
{
    public class MLCreditScoringService : IMLCreditScoringService
    {
        public const int Seed = 42;
        public const int SampleCount = 2000;
        public const double TestFraction = 0.2;

        private readonly MLContext mlContext;
        private ITransformer? model;
        private readonly object _lock = new();

        public bool IsModelTrained => model != null;
        public ModelEvaluation Evaluation { get; }

        public MLCreditScoringService()
        {
            mlContext = new MLContext(seed: Seed);
            var all = mlContext.Data.LoadFromEnumerable(GenerateSyntheticTrainingData(SampleCount));
            var split = mlContext.Data.TrainTestSplit(all, testFraction: TestFraction, seed: Seed);

            model = BuildPipeline().Fit(split.TrainSet);
            Evaluation = Evaluate(split.TrainSet, split.TestSet);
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

        private IEstimator<ITransformer> BuildPipeline() =>
            mlContext.Transforms.Concatenate("Features",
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

        private ModelEvaluation Evaluate(IDataView trainSet, IDataView testSet)
        {
            var predictions = model!.Transform(testSet);
            var metrics = mlContext.Regression.Evaluate(predictions, labelColumnName: "Label", scoreColumnName: "Score");

            var labels = predictions.GetColumn<float>("Label").ToArray();
            var scores = predictions.GetColumn<float>("Score").ToArray();
            var within50 = labels.Zip(scores, (l, p) => Math.Abs(l - Math.Clamp(p, 0f, 1000f)) <= 50f).Count(ok => ok);

            return new ModelEvaluation(
                Trainer: "ML.NET FastTree regression (100 trees, 20 leaves, learning rate 0.1)",
                Seed: Seed,
                TrainingRows: (int)(trainSet.GetRowCount() ?? trainSet.GetColumn<float>("Label").Count()),
                TestRows: labels.Length,
                MeanAbsoluteError: Math.Round(metrics.MeanAbsoluteError, 2),
                RootMeanSquaredError: Math.Round(metrics.RootMeanSquaredError, 2),
                RSquared: Math.Round(metrics.RSquared, 4),
                MaePercentOfScale: Math.Round(metrics.MeanAbsoluteError / 1000.0 * 100.0, 2),
                PercentWithin50Points: labels.Length == 0 ? 0 : Math.Round(100.0 * within50 / labels.Length, 1),
                LabelSource: "Synthetic profiles labelled by the rule-based CreditScoreFormula",
                Caveat: "Measures how well the model reproduces the formula on unseen synthetic rows. It says nothing about predicting real loan repayment: no real repayment data exists.");
        }

        public static IEnumerable<CreditScoreMLInput> GenerateSyntheticTrainingData(int count)
        {
            var rng = new Random(Seed);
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

        private static float ComputeRuleBasedScore(CreditScoreMLInput f) =>
            (float)CreditScoreFormula.Compute(new CreditScoreFormula.Inputs(
                IncomeEstimate: f.IncomeEstimate,
                SavingsRate: f.SavingsRate,
                TransactionsPerWeek: f.TransactionsPerWeek,
                AvgBalance: f.AvgBalance,
                MinBalanceLast30Days: f.MinBalanceLast30Days,
                BalanceVolatility: f.BalanceVolatility,
                RecurringExpenseRatio: f.RecurringExpenseRatio,
                UniqueReceiversCount: f.UniqueReceiversCount,
                WeekendTransactionRatio: f.WeekendTransactionRatio,
                OverdraftLikeEvents: f.OverdraftLikeEvents,
                RapidSpendingEvents: f.RapidSpendingEvents,
                HasGamblingTransactions: f.HasGamblingTransactions > 0.5f)).Total;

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
