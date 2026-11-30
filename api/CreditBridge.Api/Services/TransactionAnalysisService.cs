using creditbridgebackend.Classes;
using creditbridgebackend.Enums;
using creditbridgebackend.Models;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Services
{
    public class TransactionAnalysisService : ITransactionAnalysisService
    {
        private readonly dbContext db;

        public TransactionAnalysisService(dbContext _db)
        {
            db = _db;
        }

        public async Task<UserFinancialFeatures> ExtractFeaturesAsync(int userId)
        {
            var transactions = await db.Transactions
                .AsNoTracking()
                .Where(t => t.UserId == userId && !t.IsDeleted)
                .OrderBy(t => t.Date)
                .ToListAsync();

            var features = new UserFinancialFeatures { UserId = userId };

            if (transactions.Count < 2)
                return features;

            // Time-based features
            var firstDate = transactions.First().Date;
            var lastDate = transactions.Last().Date;
            var totalWeeks = Math.Max((lastDate - firstDate).TotalDays / 7.0, 1.0);

            features.TransactionsPerWeek = transactions.Count / totalWeeks;

            var weekendCount = transactions.Count(t => t.Date.DayOfWeek == DayOfWeek.Saturday || t.Date.DayOfWeek == DayOfWeek.Sunday);
            features.WeekendTransactionRatio = (double)weekendCount / transactions.Count;

            var gaps = new List<double>();
            for (int i = 1; i < transactions.Count; i++)
            {
                gaps.Add((transactions[i].Date - transactions[i - 1].Date).TotalHours);
            }
            features.TimeBetweenTransactionsStdDev = CalculateStdDev(gaps);

            // Amount-based features
            var amounts = transactions.Select(t => t.Amount).ToList();
            features.AvgTransactionAmount = amounts.Average();
            features.TransactionAmountStdDev = CalculateStdDev(amounts);

            var sortedAmounts = amounts.OrderBy(a => a).ToList();
            var p80Index = (int)(sortedAmounts.Count * 0.8);
            var p80Threshold = sortedAmounts[Math.Min(p80Index, sortedAmounts.Count - 1)];
            features.LargeTransactionRatio = (decimal)amounts.Count(a => a > p80Threshold) / amounts.Count;

            // Balance-based features
            var balances = transactions.Select(t => t.Balance).ToList();
            features.AvgBalance = balances.Average();
            features.BalanceVolatility = CalculateStdDev(balances);

            var thirtyDaysAgo = DateTime.Now.AddDays(-30);
            var recentBalances = transactions.Where(t => t.Date >= thirtyDaysAgo).Select(t => t.Balance).ToList();
            features.MinBalanceLast30Days = recentBalances.Count > 0 ? recentBalances.Min() : balances.Min();

            // Behavioral features
            features.UniqueReceiversCount = transactions
                .Where(t => !string.IsNullOrEmpty(t.ReceiverPhone))
                .Select(t => t.ReceiverPhone)
                .Distinct()
                .Count();

            var incomeTxns = transactions.Where(t => t.Direction == TransactionDirection.In).ToList();
            var expenseTxns = transactions.Where(t => t.Direction == TransactionDirection.Out).ToList();

            if (incomeTxns.Count > 0)
            {
                var totalIncome = incomeTxns.Sum(t => t.Amount);
                var totalExpenses = expenseTxns.Sum(t => t.Amount);
                var months = Math.Max(totalWeeks / 4.33, 1.0);

                features.IncomeEstimate = totalIncome / (decimal)months;
                features.SavingsRate = totalIncome > 0 ? (totalIncome - totalExpenses) / totalIncome : 0;
            }

            if (expenseTxns.Count > 0)
            {
                var recurringExpenses = expenseTxns.Count(t => t.IsRecurring);
                features.RecurringExpenseRatio = (decimal)recurringExpenses / expenseTxns.Count;
            }

            // Risk indicators
            features.OverdraftLikeEvents = transactions.Count(t => t.Balance < 1.0m);

            // Rapid spending: 3+ outgoing transactions within 1 hour
            var outgoing = transactions.Where(t => t.Direction == TransactionDirection.Out).OrderBy(t => t.Date).ToList();
            int rapidEvents = 0;
            for (int i = 0; i < outgoing.Count - 2; i++)
            {
                if ((outgoing[i + 2].Date - outgoing[i].Date).TotalHours <= 1.0)
                    rapidEvents++;
            }
            features.RapidSpendingEvents = rapidEvents;

            // Gambling detection via merchant category codes
            features.HasGamblingTransactions = transactions.Any(t =>
                t.Category == Category.Entertainment &&
                (t.MerchantCategoryCode == MerchantCategoryCode.SportsAndRecreation ||
                 t.MerchantCategoryCode == MerchantCategoryCode.EventsAndTickets));

            return features;
        }

        public Category CategorizeTransaction(Transaction transaction)
        {
            // Direct mapping from TransactionType
            switch (transaction.Type)
            {
                case TransactionType.Airtime:
                    return Category.AirtimeAndData;
                case TransactionType.Fees:
                    return Category.FeesAndCharges;
                case TransactionType.Reversal:
                    return Category.Financial;
                case TransactionType.CashIn:
                case TransactionType.CashOut:
                case TransactionType.BankTransfer:
                    return Category.Financial;
                case TransactionType.PeerToPeer:
                    return transaction.Direction == TransactionDirection.In ? Category.Income : Category.Transfers;
            }

            // MerchantCategoryCode-based mapping for BillPayment and MerchantPayment
            var mcc = transaction.MerchantCategoryCode;
            if (mcc >= MerchantCategoryCode.Electricity && mcc <= MerchantCategoryCode.InternetServices)
                return Category.Utilities;
            if (mcc >= MerchantCategoryCode.Bank && mcc <= MerchantCategoryCode.Fees)
                return Category.Financial;
            if (mcc >= MerchantCategoryCode.GroceryStores && mcc <= MerchantCategoryCode.Pharmacies)
                return Category.Shopping;
            if (mcc >= MerchantCategoryCode.Restaurants && mcc <= MerchantCategoryCode.Hotels)
                return Category.FoodAndGroceries;
            if (mcc >= MerchantCategoryCode.Transport && mcc <= MerchantCategoryCode.Parking)
                return Category.Transport;
            if (mcc >= MerchantCategoryCode.Education && mcc <= MerchantCategoryCode.Universities)
                return Category.Education;
            if (mcc >= MerchantCategoryCode.MedicalServices && mcc <= MerchantCategoryCode.PharmaciesMedical)
                return Category.Health;
            if (mcc >= MerchantCategoryCode.Entertainment && mcc <= MerchantCategoryCode.EventsAndTickets)
                return Category.Entertainment;
            if (mcc >= MerchantCategoryCode.GovernmentServices && mcc <= MerchantCategoryCode.Fines)
                return Category.Other;
            if (mcc == MerchantCategoryCode.Charity)
                return Category.Other;
            if (mcc == MerchantCategoryCode.Subscription)
                return Category.Utilities;

            return Category.Other;
        }

        private static double CalculateStdDev(List<double> values)
        {
            if (values.Count < 2) return 0;
            var avg = values.Average();
            var sumSqDiff = values.Sum(v => (v - avg) * (v - avg));
            return Math.Sqrt(sumSqDiff / (values.Count - 1));
        }

        private static decimal CalculateStdDev(List<decimal> values)
        {
            if (values.Count < 2) return 0;
            var avg = values.Average();
            var sumSqDiff = values.Sum(v => (v - avg) * (v - avg));
            return (decimal)Math.Sqrt((double)(sumSqDiff / (values.Count - 1)));
        }
    }
}
