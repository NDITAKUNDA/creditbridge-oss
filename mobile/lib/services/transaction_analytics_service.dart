import '../models/transaction.dart';

/// Analytics data for a specific time period
class PeriodAnalytics {
  final DateTime startDate;
  final DateTime endDate;
  final double totalIncome;
  final double totalExpenses;
  final double netBalance;
  final int transactionCount;
  final Map<String, double> incomeByPlatform;
  final Map<String, double> expensesByPlatform;
  final Map<TransactionType, double> amountByType;
  final Map<TransactionType, int> countByType;

  PeriodAnalytics({
    required this.startDate,
    required this.endDate,
    required this.totalIncome,
    required this.totalExpenses,
    required this.netBalance,
    required this.transactionCount,
    required this.incomeByPlatform,
    required this.expensesByPlatform,
    required this.amountByType,
    required this.countByType,
  });
}

/// Monthly summary for trends
class MonthlySummary {
  final int year;
  final int month;
  final double income;
  final double expenses;
  final double balance;
  final int transactionCount;

  MonthlySummary({
    required this.year,
    required this.month,
    required this.income,
    required this.expenses,
    required this.balance,
    required this.transactionCount,
  });

  String get monthName {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }

  String get label => '$monthName $year';
}

/// Account/Platform summary
class AccountSummary {
  final String platform;
  final double totalIncome;
  final double totalExpenses;
  final double netBalance;
  final int transactionCount;
  final DateTime? lastTransactionDate;
  final double? lastKnownBalance;

  AccountSummary({
    required this.platform,
    required this.totalIncome,
    required this.totalExpenses,
    required this.netBalance,
    required this.transactionCount,
    this.lastTransactionDate,
    this.lastKnownBalance,
  });
}

/// Currency breakdown
class CurrencySummary {
  final String currency;
  final double totalIncome;
  final double totalExpenses;
  final double netBalance;
  final int transactionCount;

  CurrencySummary({
    required this.currency,
    required this.totalIncome,
    required this.totalExpenses,
    required this.netBalance,
    required this.transactionCount,
  });
}

/// Service for calculating transaction analytics
class TransactionAnalyticsService {
  /// Check if transaction is income
  bool _isIncome(TransactionType type) {
    return type == TransactionType.received || type == TransactionType.deposit;
  }

  /// Check if transaction is expense
  bool _isExpense(TransactionType type) {
    return type == TransactionType.sent ||
        type == TransactionType.billPayment ||
        type == TransactionType.airtime ||
        type == TransactionType.withdrawal;
  }

  /// Calculate analytics for a list of transactions
  PeriodAnalytics calculateAnalytics(List<Transaction> transactions) {
    if (transactions.isEmpty) {
      return PeriodAnalytics(
        startDate: DateTime.now(),
        endDate: DateTime.now(),
        totalIncome: 0,
        totalExpenses: 0,
        netBalance: 0,
        transactionCount: 0,
        incomeByPlatform: {},
        expensesByPlatform: {},
        amountByType: {},
        countByType: {},
      );
    }

    double totalIncome = 0;
    double totalExpenses = 0;
    final incomeByPlatform = <String, double>{};
    final expensesByPlatform = <String, double>{};
    final amountByType = <TransactionType, double>{};
    final countByType = <TransactionType, int>{};

    DateTime? earliestDate;
    DateTime? latestDate;

    for (final txn in transactions) {
      // Track date range
      if (earliestDate == null || txn.date.isBefore(earliestDate)) {
        earliestDate = txn.date;
      }
      if (latestDate == null || txn.date.isAfter(latestDate)) {
        latestDate = txn.date;
      }

      final platform = txn.platform ?? 'Unknown';

      // Calculate income/expense
      if (_isIncome(txn.type)) {
        totalIncome += txn.amount;
        incomeByPlatform[platform] = (incomeByPlatform[platform] ?? 0) + txn.amount;
      } else if (_isExpense(txn.type)) {
        totalExpenses += txn.amount;
        expensesByPlatform[platform] = (expensesByPlatform[platform] ?? 0) + txn.amount;
      }

      // Track by type
      amountByType[txn.type] = (amountByType[txn.type] ?? 0) + txn.amount;
      countByType[txn.type] = (countByType[txn.type] ?? 0) + 1;
    }

    return PeriodAnalytics(
      startDate: earliestDate ?? DateTime.now(),
      endDate: latestDate ?? DateTime.now(),
      totalIncome: totalIncome,
      totalExpenses: totalExpenses,
      netBalance: totalIncome - totalExpenses,
      transactionCount: transactions.length,
      incomeByPlatform: incomeByPlatform,
      expensesByPlatform: expensesByPlatform,
      amountByType: amountByType,
      countByType: countByType,
    );
  }

  /// Get monthly summaries for the last N months
  List<MonthlySummary> getMonthlyTrends(List<Transaction> transactions, {int months = 6}) {
    final now = DateTime.now();
    final summaries = <MonthlySummary>[];

    for (int i = months - 1; i >= 0; i--) {
      final targetDate = DateTime(now.year, now.month - i, 1);
      final year = targetDate.year;
      final month = targetDate.month;

      final monthTransactions = transactions.where((txn) {
        return txn.date.year == year && txn.date.month == month;
      }).toList();

      double income = 0;
      double expenses = 0;

      for (final txn in monthTransactions) {
        if (_isIncome(txn.type)) {
          income += txn.amount;
        } else if (_isExpense(txn.type)) {
          expenses += txn.amount;
        }
      }

      summaries.add(MonthlySummary(
        year: year,
        month: month,
        income: income,
        expenses: expenses,
        balance: income - expenses,
        transactionCount: monthTransactions.length,
      ));
    }

    return summaries;
  }

  /// Get summary by account/platform
  List<AccountSummary> getAccountSummaries(List<Transaction> transactions) {
    final platformMap = <String, List<Transaction>>{};

    for (final txn in transactions) {
      final platform = txn.platform ?? 'Unknown';
      platformMap.putIfAbsent(platform, () => []).add(txn);
    }

    final summaries = <AccountSummary>[];

    for (final entry in platformMap.entries) {
      final platform = entry.key;
      final txns = entry.value;

      double income = 0;
      double expenses = 0;
      DateTime? lastDate;
      double? lastBalance;

      // Sort by date to find latest
      txns.sort((a, b) => b.date.compareTo(a.date));

      for (final txn in txns) {
        if (_isIncome(txn.type)) {
          income += txn.amount;
        } else if (_isExpense(txn.type)) {
          expenses += txn.amount;
        }
      }

      if (txns.isNotEmpty) {
        lastDate = txns.first.date;
        lastBalance = txns.first.balance;
      }

      summaries.add(AccountSummary(
        platform: platform,
        totalIncome: income,
        totalExpenses: expenses,
        netBalance: income - expenses,
        transactionCount: txns.length,
        lastTransactionDate: lastDate,
        lastKnownBalance: lastBalance,
      ));
    }

    // Sort by transaction count descending
    summaries.sort((a, b) => b.transactionCount.compareTo(a.transactionCount));

    return summaries;
  }

  /// Get summary by currency
  List<CurrencySummary> getCurrencySummaries(List<Transaction> transactions) {
    final currencyMap = <String, List<Transaction>>{};

    for (final txn in transactions) {
      currencyMap.putIfAbsent(txn.currency, () => []).add(txn);
    }

    final summaries = <CurrencySummary>[];

    for (final entry in currencyMap.entries) {
      final currency = entry.key;
      final txns = entry.value;

      double income = 0;
      double expenses = 0;

      for (final txn in txns) {
        if (_isIncome(txn.type)) {
          income += txn.amount;
        } else if (_isExpense(txn.type)) {
          expenses += txn.amount;
        }
      }

      summaries.add(CurrencySummary(
        currency: currency,
        totalIncome: income,
        totalExpenses: expenses,
        netBalance: income - expenses,
        transactionCount: txns.length,
      ));
    }

    // Sort by transaction count descending
    summaries.sort((a, b) => b.transactionCount.compareTo(a.transactionCount));

    return summaries;
  }

  /// Get transactions for a specific date range
  List<Transaction> filterByDateRange(
    List<Transaction> transactions,
    DateTime startDate,
    DateTime endDate,
  ) {
    return transactions.where((txn) {
      return txn.date.isAfter(startDate.subtract(const Duration(days: 1))) &&
          txn.date.isBefore(endDate.add(const Duration(days: 1)));
    }).toList();
  }

  /// Get average transaction amount
  double getAverageTransactionAmount(List<Transaction> transactions) {
    if (transactions.isEmpty) return 0;
    final total = transactions.fold<double>(0, (sum, txn) => sum + txn.amount);
    return total / transactions.length;
  }

  /// Get largest transaction
  Transaction? getLargestTransaction(List<Transaction> transactions) {
    if (transactions.isEmpty) return null;
    return transactions.reduce((a, b) => a.amount > b.amount ? a : b);
  }

  /// Get most frequent transaction type
  TransactionType? getMostFrequentType(List<Transaction> transactions) {
    if (transactions.isEmpty) return null;

    final countByType = <TransactionType, int>{};
    for (final txn in transactions) {
      countByType[txn.type] = (countByType[txn.type] ?? 0) + 1;
    }

    return countByType.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }
}
