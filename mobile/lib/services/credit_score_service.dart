import 'dart:math';
import '../models/transaction.dart';
import '../models/credit_score.dart';

/// Score factor with individual score and weight
class ScoreFactor {
  final String name;
  final String description;
  final double score; // 0.0 to 1.0
  final double weight; // Contribution to total score
  final String rating;
  final String tip;

  ScoreFactor({
    required this.name,
    required this.description,
    required this.score,
    required this.weight,
    required this.rating,
    required this.tip,
  });

  int get points => (score * weight * 550).round(); // Max 550 points from factors

  static String getRating(double score) {
    if (score >= 0.9) return 'Excellent';
    if (score >= 0.75) return 'Very Good';
    if (score >= 0.6) return 'Good';
    if (score >= 0.4) return 'Fair';
    return 'Needs Work';
  }
}

/// Score history entry
class ScoreHistoryEntry {
  final DateTime date;
  final int score;
  final int change;

  ScoreHistoryEntry({
    required this.date,
    required this.score,
    required this.change,
  });
}

/// Recommendation for improving score
class ScoreRecommendation {
  final String title;
  final String description;
  final String icon;
  final int potentialPoints;
  final String actionType; // 'sync', 'upload', 'maintain', 'diversify'

  ScoreRecommendation({
    required this.title,
    required this.description,
    required this.icon,
    required this.potentialPoints,
    required this.actionType,
  });
}

/// Complete credit score result with breakdown
class CreditScoreResult {
  final int score;
  final String category;
  final DateTime calculatedAt;
  final List<ScoreFactor> factors;
  final List<ScoreRecommendation> recommendations;
  final int transactionCount;
  final int accountsUsed;
  final DateTime? oldestTransaction;
  final DateTime? newestTransaction;

  CreditScoreResult({
    required this.score,
    required this.category,
    required this.calculatedAt,
    required this.factors,
    required this.recommendations,
    required this.transactionCount,
    required this.accountsUsed,
    this.oldestTransaction,
    this.newestTransaction,
  });

  /// Get color for score category
  String get categoryColor {
    if (score >= 800) return 'excellent';
    if (score >= 740) return 'veryGood';
    if (score >= 670) return 'good';
    if (score >= 580) return 'fair';
    return 'poor';
  }
}

/// Service for calculating credit scores from transaction data
class CreditScoreService {
  // Score ranges (300-850 scale like traditional credit scores)
  static const int minScore = 300;
  static const int maxScore = 850;
  static const int baseScore = 300;
  static const int maxFactorPoints = 550; // 850 - 300

  // Weight distribution for scoring factors
  static const double transactionFrequencyWeight = 0.25;
  static const double incomeStabilityWeight = 0.25;
  static const double balanceConsistencyWeight = 0.20;
  static const double accountTenureWeight = 0.15;
  static const double transactionDiversityWeight = 0.15;

  /// Calculate complete credit score from transactions
  CreditScoreResult calculateScore(List<Transaction> transactions) {
    if (transactions.isEmpty) {
      return _createEmptyScoreResult();
    }

    // Calculate individual factors
    final frequencyFactor = _calculateTransactionFrequency(transactions);
    final incomeFactor = _calculateIncomeStability(transactions);
    final balanceFactor = _calculateBalanceConsistency(transactions);
    final tenureFactor = _calculateAccountTenure(transactions);
    final diversityFactor = _calculateTransactionDiversity(transactions);

    final factors = [
      frequencyFactor,
      incomeFactor,
      balanceFactor,
      tenureFactor,
      diversityFactor,
    ];

    // Calculate total score
    final totalPoints = factors.fold<double>(0, (sum, f) => sum + f.points);
    final score = (baseScore + totalPoints).clamp(minScore, maxScore).round();

    // Get recommendations
    final recommendations = _generateRecommendations(factors, transactions);

    // Get transaction metadata
    final sortedByDate = List<Transaction>.from(transactions)
      ..sort((a, b) => a.date.compareTo(b.date));
    final platforms = transactions
        .map((t) => t.platform)
        .whereType<String>()
        .toSet();

    return CreditScoreResult(
      score: score,
      category: CreditScore.getScoreCategory(score),
      calculatedAt: DateTime.now(),
      factors: factors,
      recommendations: recommendations,
      transactionCount: transactions.length,
      accountsUsed: platforms.length,
      oldestTransaction: sortedByDate.isNotEmpty ? sortedByDate.first.date : null,
      newestTransaction: sortedByDate.isNotEmpty ? sortedByDate.last.date : null,
    );
  }

  /// Calculate transaction frequency score
  /// Measures how regularly the user transacts
  ScoreFactor _calculateTransactionFrequency(List<Transaction> transactions) {
    if (transactions.isEmpty) {
      return _createEmptyFactor(
        'Transaction Frequency',
        transactionFrequencyWeight,
        'Sync more transactions to improve this factor',
      );
    }

    // Get date range
    final sortedByDate = List<Transaction>.from(transactions)
      ..sort((a, b) => a.date.compareTo(b.date));
    final oldestDate = sortedByDate.first.date;
    final newestDate = sortedByDate.last.date;
    final daySpan = newestDate.difference(oldestDate).inDays + 1;

    if (daySpan == 0) {
      return _createEmptyFactor(
        'Transaction Frequency',
        transactionFrequencyWeight,
        'Need more transaction history',
      );
    }

    // Calculate average transactions per week
    final weeks = max(1, daySpan / 7);
    final transactionsPerWeek = transactions.length / weeks;

    // Score based on transactions per week
    // 0-1: poor, 1-3: fair, 3-7: good, 7-14: very good, 14+: excellent
    double score;
    if (transactionsPerWeek >= 14) {
      score = 1.0;
    } else if (transactionsPerWeek >= 7) {
      score = 0.75 + (transactionsPerWeek - 7) / 28; // 0.75-1.0
    } else if (transactionsPerWeek >= 3) {
      score = 0.5 + (transactionsPerWeek - 3) / 16; // 0.5-0.75
    } else if (transactionsPerWeek >= 1) {
      score = 0.25 + (transactionsPerWeek - 1) / 8; // 0.25-0.5
    } else {
      score = transactionsPerWeek * 0.25; // 0-0.25
    }

    final tip = score < 0.6
        ? 'Increase transaction activity to improve this score'
        : 'Great job! Maintain your regular transaction activity';

    return ScoreFactor(
      name: 'Transaction Frequency',
      description: '${transactionsPerWeek.toStringAsFixed(1)} transactions/week',
      score: score,
      weight: transactionFrequencyWeight,
      rating: ScoreFactor.getRating(score),
      tip: tip,
    );
  }

  /// Calculate income stability score
  /// Measures regularity and consistency of income
  ScoreFactor _calculateIncomeStability(List<Transaction> transactions) {
    // Filter income transactions
    final incomeTransactions = transactions
        .where((t) =>
            t.type == TransactionType.received ||
            t.type == TransactionType.deposit)
        .toList();

    if (incomeTransactions.isEmpty) {
      return _createEmptyFactor(
        'Income Stability',
        incomeStabilityWeight,
        'No income transactions found - sync more data',
      );
    }

    // Group income by month
    final incomeByMonth = <String, double>{};
    for (final txn in incomeTransactions) {
      final monthKey = '${txn.date.year}-${txn.date.month.toString().padLeft(2, '0')}';
      incomeByMonth[monthKey] = (incomeByMonth[monthKey] ?? 0) + txn.amount;
    }

    if (incomeByMonth.length < 2) {
      return ScoreFactor(
        name: 'Income Stability',
        description: 'Limited income data available',
        score: 0.4,
        weight: incomeStabilityWeight,
        rating: 'Fair',
        tip: 'Sync more months of transaction history',
      );
    }

    // Calculate coefficient of variation (lower = more stable)
    final incomeValues = incomeByMonth.values.toList();
    final mean = incomeValues.reduce((a, b) => a + b) / incomeValues.length;
    final variance = incomeValues.fold<double>(
          0,
          (sum, val) => sum + pow(val - mean, 2),
        ) /
        incomeValues.length;
    final stdDev = sqrt(variance);
    final coefficientOfVariation = mean > 0 ? stdDev / mean : 1.0;

    // Score based on CV (0 = perfect stability, >1 = very unstable)
    double score;
    if (coefficientOfVariation <= 0.1) {
      score = 1.0; // Excellent stability
    } else if (coefficientOfVariation <= 0.25) {
      score = 0.85 + (0.25 - coefficientOfVariation) * 0.6; // Very good
    } else if (coefficientOfVariation <= 0.5) {
      score = 0.6 + (0.5 - coefficientOfVariation) * 1.0; // Good
    } else if (coefficientOfVariation <= 0.75) {
      score = 0.4 + (0.75 - coefficientOfVariation) * 0.8; // Fair
    } else {
      score = max(0.1, 0.4 - (coefficientOfVariation - 0.75) * 0.4);
    }

    final tip = score < 0.6
        ? 'Try to maintain consistent income patterns'
        : 'Your income shows good consistency';

    return ScoreFactor(
      name: 'Income Stability',
      description: 'Analyzed ${incomeByMonth.length} months of income',
      score: score.clamp(0.0, 1.0),
      weight: incomeStabilityWeight,
      rating: ScoreFactor.getRating(score),
      tip: tip,
    );
  }

  /// Calculate balance consistency score
  /// Measures how well user maintains positive balances
  ScoreFactor _calculateBalanceConsistency(List<Transaction> transactions) {
    // Get transactions with balance data
    final withBalance = transactions.where((t) => t.balance != null).toList();

    if (withBalance.isEmpty) {
      return ScoreFactor(
        name: 'Balance History',
        description: 'No balance data available',
        score: 0.5, // Neutral score when no data
        weight: balanceConsistencyWeight,
        rating: 'Fair',
        tip: 'Balance data helps improve accuracy',
      );
    }

    // Calculate metrics
    final balances = withBalance.map((t) => t.balance!).toList();
    final positiveBalances = balances.where((b) => b > 0).length;
    final positiveRatio = positiveBalances / balances.length;

    // Calculate average balance trend
    double avgBalance = balances.reduce((a, b) => a + b) / balances.length;

    // Score based on positive balance ratio and average
    double score = positiveRatio * 0.7; // 70% weight on always positive

    // Bonus for higher average balance
    if (avgBalance > 100) {
      score += 0.15;
    } else if (avgBalance > 50) {
      score += 0.1;
    } else if (avgBalance > 0) {
      score += 0.05;
    }

    // Bonus for consistency (low variance)
    if (balances.length > 1) {
      final mean = balances.reduce((a, b) => a + b) / balances.length;
      final variance = balances.fold<double>(0, (sum, b) => sum + pow(b - mean, 2)) /
          balances.length;
      final cv = mean > 0 ? sqrt(variance) / mean : 1.0;
      if (cv < 0.5) {
        score += 0.15;
      } else if (cv < 1.0) {
        score += 0.1;
      }
    }

    score = score.clamp(0.0, 1.0);

    final tip = positiveRatio < 0.8
        ? 'Try to maintain positive balances more consistently'
        : 'Great balance management!';

    return ScoreFactor(
      name: 'Balance History',
      description: '${(positiveRatio * 100).toStringAsFixed(0)}% positive balances',
      score: score,
      weight: balanceConsistencyWeight,
      rating: ScoreFactor.getRating(score),
      tip: tip,
    );
  }

  /// Calculate account tenure score
  /// Longer history = better score
  ScoreFactor _calculateAccountTenure(List<Transaction> transactions) {
    if (transactions.isEmpty) {
      return _createEmptyFactor(
        'Account Tenure',
        accountTenureWeight,
        'Sync historical transactions to build tenure',
      );
    }

    // Get date range
    final sortedByDate = List<Transaction>.from(transactions)
      ..sort((a, b) => a.date.compareTo(b.date));
    final oldestDate = sortedByDate.first.date;
    final daysSinceOldest = DateTime.now().difference(oldestDate).inDays;
    final months = daysSinceOldest / 30;

    // Score based on months of history
    // 0-1 month: 0.2, 1-3: 0.4, 3-6: 0.6, 6-12: 0.8, 12+: 1.0
    double score;
    if (months >= 12) {
      score = 1.0;
    } else if (months >= 6) {
      score = 0.8 + (months - 6) / 30; // 0.8-1.0
    } else if (months >= 3) {
      score = 0.6 + (months - 3) / 15; // 0.6-0.8
    } else if (months >= 1) {
      score = 0.4 + (months - 1) / 10; // 0.4-0.6
    } else {
      score = 0.2 + months * 0.2; // 0.2-0.4
    }

    final tip = months < 6
        ? 'Keep using the app to build credit history'
        : 'Good credit history established!';

    return ScoreFactor(
      name: 'Account Tenure',
      description: '${months.toStringAsFixed(0)} months of history',
      score: score.clamp(0.0, 1.0),
      weight: accountTenureWeight,
      rating: ScoreFactor.getRating(score),
      tip: tip,
    );
  }

  /// Calculate transaction diversity score
  /// Measures variety of transaction types and platforms
  ScoreFactor _calculateTransactionDiversity(List<Transaction> transactions) {
    if (transactions.isEmpty) {
      return _createEmptyFactor(
        'Transaction Diversity',
        transactionDiversityWeight,
        'Add more transaction types to improve diversity',
      );
    }

    // Count unique transaction types used
    final typesUsed = transactions.map((t) => t.type).toSet();
    final typeCount = typesUsed.length;

    // Count unique platforms used
    final platforms = transactions
        .map((t) => t.platform)
        .whereType<String>()
        .toSet();
    final platformCount = platforms.length;

    // Score based on diversity
    // Types: 1=0.2, 2=0.4, 3=0.6, 4=0.8, 5+=1.0
    // Platforms: 1=0.5, 2=0.75, 3+=1.0
    final typeScore = min(1.0, typeCount * 0.2);
    final platformScore = platformCount >= 3
        ? 1.0
        : platformCount == 2
            ? 0.75
            : 0.5;

    final score = (typeScore * 0.6 + platformScore * 0.4).clamp(0.0, 1.0);

    final tip = typeCount < 3
        ? 'Use your accounts for different transaction types'
        : 'Good transaction variety!';

    return ScoreFactor(
      name: 'Transaction Diversity',
      description: '$typeCount types, $platformCount platforms',
      score: score,
      weight: transactionDiversityWeight,
      rating: ScoreFactor.getRating(score),
      tip: tip,
    );
  }

  /// Create empty score factor
  ScoreFactor _createEmptyFactor(String name, double weight, String tip) {
    return ScoreFactor(
      name: name,
      description: 'No data available',
      score: 0.0,
      weight: weight,
      rating: 'Needs Data',
      tip: tip,
    );
  }

  /// Create empty score result
  CreditScoreResult _createEmptyScoreResult() {
    return CreditScoreResult(
      score: baseScore,
      category: 'No Data',
      calculatedAt: DateTime.now(),
      factors: [
        _createEmptyFactor('Transaction Frequency', transactionFrequencyWeight,
            'Sync transactions to calculate score'),
        _createEmptyFactor('Income Stability', incomeStabilityWeight,
            'Sync transactions to calculate score'),
        _createEmptyFactor('Balance History', balanceConsistencyWeight,
            'Sync transactions to calculate score'),
        _createEmptyFactor('Account Tenure', accountTenureWeight,
            'Sync transactions to calculate score'),
        _createEmptyFactor('Transaction Diversity', transactionDiversityWeight,
            'Sync transactions to calculate score'),
      ],
      recommendations: [
        ScoreRecommendation(
          title: 'Sync Your Transactions',
          description: 'Import your mobile money and bank SMS to start building your credit score',
          icon: 'sync',
          potentialPoints: 200,
          actionType: 'sync',
        ),
      ],
      transactionCount: 0,
      accountsUsed: 0,
    );
  }

  /// Generate personalized recommendations
  List<ScoreRecommendation> _generateRecommendations(
    List<ScoreFactor> factors,
    List<Transaction> transactions,
  ) {
    final recommendations = <ScoreRecommendation>[];

    // Sort factors by score (lowest first)
    final sortedFactors = List<ScoreFactor>.from(factors)
      ..sort((a, b) => a.score.compareTo(b.score));

    for (final factor in sortedFactors) {
      if (factor.score < 0.7 && recommendations.length < 3) {
        recommendations.add(_getRecommendationForFactor(factor));
      }
    }

    // Always suggest data quality improvements if few transactions
    if (transactions.length < 50) {
      recommendations.add(ScoreRecommendation(
        title: 'Sync More Transactions',
        description: 'Import more historical data to improve score accuracy',
        icon: 'sync',
        potentialPoints: 30,
        actionType: 'sync',
      ));
    }

    // Suggest adding accounts if only one platform
    final platforms = transactions
        .map((t) => t.platform)
        .whereType<String>()
        .toSet();
    if (platforms.length == 1) {
      recommendations.add(ScoreRecommendation(
        title: 'Link More Accounts',
        description: 'Add bank accounts or other mobile money accounts',
        icon: 'add_account',
        potentialPoints: 25,
        actionType: 'diversify',
      ));
    }

    return recommendations.take(4).toList();
  }

  /// Get recommendation for a specific factor
  ScoreRecommendation _getRecommendationForFactor(ScoreFactor factor) {
    switch (factor.name) {
      case 'Transaction Frequency':
        return ScoreRecommendation(
          title: 'Increase Activity',
          description: 'Make regular transactions to show financial engagement',
          icon: 'trending_up',
          potentialPoints: (50 * (1 - factor.score)).round(),
          actionType: 'maintain',
        );
      case 'Income Stability':
        return ScoreRecommendation(
          title: 'Maintain Consistent Income',
          description: 'Regular income deposits improve your score',
          icon: 'account_balance',
          potentialPoints: (50 * (1 - factor.score)).round(),
          actionType: 'maintain',
        );
      case 'Balance History':
        return ScoreRecommendation(
          title: 'Keep Positive Balances',
          description: 'Avoid zero or negative balances when possible',
          icon: 'savings',
          potentialPoints: (40 * (1 - factor.score)).round(),
          actionType: 'maintain',
        );
      case 'Account Tenure':
        return ScoreRecommendation(
          title: 'Build History',
          description: 'Continue using your accounts to build credit history',
          icon: 'history',
          potentialPoints: (30 * (1 - factor.score)).round(),
          actionType: 'maintain',
        );
      case 'Transaction Diversity':
        return ScoreRecommendation(
          title: 'Diversify Transactions',
          description: 'Use different transaction types (payments, transfers, etc.)',
          icon: 'category',
          potentialPoints: (30 * (1 - factor.score)).round(),
          actionType: 'diversify',
        );
      default:
        return ScoreRecommendation(
          title: 'Improve Your Score',
          description: factor.tip,
          icon: 'info',
          potentialPoints: 20,
          actionType: 'maintain',
        );
    }
  }

  /// Convert result to CreditScore model for storage
  CreditScore resultToCreditScore(
    CreditScoreResult result,
    String userId,
    String scoreId,
  ) {
    return CreditScore(
      id: 0,
      userId: 0,
      score: result.score,
      calculatedAt: result.calculatedAt,
      expiresAt: DateTime.now().add(const Duration(days: 90)),
      createdDate: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }
}
