class Consent {
  final String id;
  final String userId;
  final String consentType;
  final String consentText;
  final bool granted;
  final DateTime? grantedAt;
  final DateTime? revokedAt;
  final String? ipAddress;
  final DateTime createdAt;
  final DateTime updatedAt;

  Consent({
    required this.id,
    required this.userId,
    required this.consentType,
    required this.consentText,
    required this.granted,
    this.grantedAt,
    this.revokedAt,
    this.ipAddress,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Consent.fromJson(Map<String, dynamic> json) {
    return Consent(
      id: json['id'],
      userId: json['user_id'],
      consentType: json['consent_type'],
      consentText: json['consent_text'],
      granted: json['granted'] == 1,
      grantedAt: json['granted_at'] != null
          ? DateTime.parse(json['granted_at'])
          : null,
      revokedAt: json['revoked_at'] != null
          ? DateTime.parse(json['revoked_at'])
          : null,
      ipAddress: json['ip_address'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'consent_type': consentType,
      'consent_text': consentText,
      'granted': granted ? 1 : 0,
      'granted_at': grantedAt?.toIso8601String(),
      'revoked_at': revokedAt?.toIso8601String(),
      'ip_address': ipAddress,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Helper to check if consent is currently active
  bool get isActive => granted && revokedAt == null;
}
