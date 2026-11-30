class CreditScoreInsights {
  final int currentScore;
  final String tier;
  final double percentile;
  final int? previousScore;
  final int scoreChange;
  final String trendDirection;
  final List<String> tips;
  final String? strongestFactor;
  final String? weakestFactor;

  CreditScoreInsights({
    required this.currentScore,
    required this.tier,
    required this.percentile,
    this.previousScore,
    required this.scoreChange,
    required this.trendDirection,
    required this.tips,
    this.strongestFactor,
    this.weakestFactor,
  });

  factory CreditScoreInsights.fromJson(Map<String, dynamic> json) {
    return CreditScoreInsights(
      currentScore: json['CurrentScore'] ?? json['currentScore'] ?? 0,
      tier: json['Tier'] ?? json['tier'] ?? 'Unknown',
      percentile: (json['Percentile'] ?? json['percentile'] ?? 0).toDouble(),
      previousScore: json['PreviousScore'] ?? json['previousScore'],
      scoreChange: json['ScoreChange'] ?? json['scoreChange'] ?? 0,
      trendDirection: json['TrendDirection'] ?? json['trendDirection'] ?? 'Stable',
      tips: List<String>.from(json['Tips'] ?? json['tips'] ?? []),
      strongestFactor: json['StrongestFactor'] ?? json['strongestFactor'],
      weakestFactor: json['WeakestFactor'] ?? json['weakestFactor'],
    );
  }
}
