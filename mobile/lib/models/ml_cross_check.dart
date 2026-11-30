/// Rule-based score vs. the ML.NET model's prediction for a user
/// (GET /credit-scores/{userId}/ml-crosscheck). The rule-based score is the
/// official one; the ML value is only a consistency check.
class MlCrossCheck {
  final int ruleBasedScore;
  final int mlScore;
  final int differencePoints;
  final double modelMaePoints;
  final double modelRSquared;

  const MlCrossCheck({
    required this.ruleBasedScore,
    required this.mlScore,
    required this.differencePoints,
    required this.modelMaePoints,
    required this.modelRSquared,
  });

  /// Agreement threshold used by the API.
  bool get agrees => differencePoints.abs() <= 50;

  factory MlCrossCheck.fromJson(Map<String, dynamic> json) {
    final model = (json['Model'] as Map<String, dynamic>?) ?? const {};
    return MlCrossCheck(
      ruleBasedScore: (json['RuleBasedScore'] as num?)?.toInt() ?? 0,
      mlScore: (json['MlCrossCheckScore'] as num?)?.toInt() ?? 0,
      differencePoints: (json['DifferencePoints'] as num?)?.toInt() ?? 0,
      modelMaePoints: (model['MeanAbsoluteError'] as num?)?.toDouble() ?? 0,
      modelRSquared: (model['RSquared'] as num?)?.toDouble() ?? 0,
    );
  }
}
