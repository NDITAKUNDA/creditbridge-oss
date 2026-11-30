class CreditScoreFactor {
  final int id;
  final int creditScoreId;
  final String factorName;
  final double weight;
  final double value;
  final String? description;

  CreditScoreFactor({
    required this.id,
    required this.creditScoreId,
    required this.factorName,
    required this.weight,
    required this.value,
    this.description,
  });

  /// Human-readable display name
  String get displayName {
    switch (factorName) {
      case 'IncomeStability': return 'Income Stability';
      case 'TransactionFrequency': return 'Transaction Frequency';
      case 'BalanceHealth': return 'Balance Health';
      case 'SpendingDiscipline': return 'Spending Discipline';
      case 'AccountActivity': return 'Account Activity';
      case 'RiskIndicators': return 'Risk Indicators';
      default: return factorName;
    }
  }

  /// Rating based on value (0-100)
  String get rating {
    if (value >= 80) return 'Excellent';
    if (value >= 60) return 'Good';
    if (value >= 40) return 'Fair';
    if (value >= 20) return 'Poor';
    return 'Very Poor';
  }

  factory CreditScoreFactor.fromJson(Map<String, dynamic> json) {
    return CreditScoreFactor(
      id: json['Id'] ?? json['id'] ?? 0,
      creditScoreId: json['CreditScoreId'] ?? json['creditScoreId'] ?? 0,
      factorName: json['FactorName'] ?? json['factorName'] ?? '',
      weight: (json['Weight'] ?? json['weight'] ?? 0).toDouble(),
      value: (json['Value'] ?? json['value'] ?? 0).toDouble(),
      description: json['Description'] ?? json['description'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'Id': id,
      'CreditScoreId': creditScoreId,
      'FactorName': factorName,
      'Weight': weight,
      'Value': value,
      'Description': description,
    };
  }
}
