import 'credit_score_factor.dart';

class CreditScore {
  final int id;
  final int userId;
  final int score;
  final DateTime calculatedAt;
  final DateTime expiresAt;
  final int version;
  final bool isActive;
  final DateTime createdDate;
  final DateTime updatedAt;
  final List<CreditScoreFactor> factors;

  CreditScore({
    required this.id,
    required this.userId,
    required this.score,
    required this.calculatedAt,
    required this.expiresAt,
    this.version = 1,
    this.isActive = true,
    required this.createdDate,
    required this.updatedAt,
    this.factors = const [],
  });

  /// Score tier matching API report tiers (0-1000 scale)
  String get tier {
    if (score >= 800) return 'Excellent';
    if (score >= 650) return 'Very Good';
    if (score >= 500) return 'Good';
    if (score >= 300) return 'Fair';
    return 'Poor';
  }

  String get scoreCategory => tier;

  static String getScoreCategory(int score) {
    if (score >= 800) return 'Excellent';
    if (score >= 650) return 'Very Good';
    if (score >= 500) return 'Good';
    if (score >= 300) return 'Fair';
    return 'Poor';
  }

  factory CreditScore.fromJson(Map<String, dynamic> json) {
    return CreditScore(
      id: json['Id'] ?? json['id'],
      userId: json['UserId'] ?? json['userId'],
      score: json['Score'] ?? json['score'],
      calculatedAt: DateTime.parse(json['CalculatedAt'] ?? json['calculatedAt']),
      expiresAt: DateTime.parse(json['ExpiresAt'] ?? json['expiresAt']),
      version: json['Version'] ?? json['version'] ?? 1,
      isActive: json['IsActive'] ?? json['isActive'] ?? true,
      createdDate: DateTime.parse(
          json['CreatedDate'] ?? json['createdDate'] ?? json['CalculatedAt'] ?? json['calculatedAt']),
      updatedAt: DateTime.parse(
          json['UpdatedAt'] ?? json['updatedAt'] ?? json['CalculatedAt'] ?? json['calculatedAt']),
      factors: (json['CreditScoreFactors'] ?? json['creditScoreFactors'] ?? [])
          .map<CreditScoreFactor>((f) => CreditScoreFactor.fromJson(f))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'Id': id,
      'UserId': userId,
      'Score': score,
      'CalculatedAt': calculatedAt.toIso8601String(),
      'ExpiresAt': expiresAt.toIso8601String(),
      'Version': version,
      'IsActive': isActive,
    };
  }
}
