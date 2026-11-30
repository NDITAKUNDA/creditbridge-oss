class TransactionStatistics {
  final double totalIncome;
  final double totalExpenses;
  final double netFlow;
  final int totalTransactions;
  final double avgTransactionAmount;
  final List<MonthlySummary> monthlyTrend;
  final List<CategoryBreakdown> categoryBreakdown;

  TransactionStatistics({
    required this.totalIncome,
    required this.totalExpenses,
    required this.netFlow,
    required this.totalTransactions,
    required this.avgTransactionAmount,
    required this.monthlyTrend,
    required this.categoryBreakdown,
  });

  factory TransactionStatistics.fromJson(Map<String, dynamic> json) {
    return TransactionStatistics(
      totalIncome: (json['TotalIncome'] ?? json['totalIncome'] ?? 0).toDouble(),
      totalExpenses: (json['TotalExpenses'] ?? json['totalExpenses'] ?? 0).toDouble(),
      netFlow: (json['NetFlow'] ?? json['netFlow'] ?? 0).toDouble(),
      totalTransactions: json['TotalTransactions'] ?? json['totalTransactions'] ?? 0,
      avgTransactionAmount: (json['AvgTransactionAmount'] ?? json['avgTransactionAmount'] ?? 0).toDouble(),
      monthlyTrend: (json['MonthlyTrend'] ?? json['monthlyTrend'] ?? [])
          .map<MonthlySummary>((m) => MonthlySummary.fromJson(m))
          .toList(),
      categoryBreakdown: (json['CategoryBreakdown'] ?? json['categoryBreakdown'] ?? [])
          .map<CategoryBreakdown>((c) => CategoryBreakdown.fromJson(c))
          .toList(),
    );
  }
}

class MonthlySummary {
  final String month;
  final double income;
  final double expenses;
  final int transactionCount;

  MonthlySummary({
    required this.month,
    required this.income,
    required this.expenses,
    required this.transactionCount,
  });

  factory MonthlySummary.fromJson(Map<String, dynamic> json) {
    return MonthlySummary(
      month: json['Month'] ?? json['month'] ?? '',
      income: (json['Income'] ?? json['income'] ?? 0).toDouble(),
      expenses: (json['Expenses'] ?? json['expenses'] ?? 0).toDouble(),
      transactionCount: json['TransactionCount'] ?? json['transactionCount'] ?? 0,
    );
  }
}

class CategoryBreakdown {
  final String category;
  final double totalAmount;
  final int count;
  final double percentage;

  CategoryBreakdown({
    required this.category,
    required this.totalAmount,
    required this.count,
    required this.percentage,
  });

  factory CategoryBreakdown.fromJson(Map<String, dynamic> json) {
    return CategoryBreakdown(
      category: json['Category'] ?? json['category'] ?? '',
      totalAmount: (json['TotalAmount'] ?? json['totalAmount'] ?? 0).toDouble(),
      count: json['Count'] ?? json['count'] ?? 0,
      percentage: (json['Percentage'] ?? json['percentage'] ?? 0).toDouble(),
    );
  }
}
