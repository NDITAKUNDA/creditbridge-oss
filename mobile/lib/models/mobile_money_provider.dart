class MobileMoneyProvider {
  final String id;
  final String name;
  final String code;
  final String country;
  final String? smsPattern;
  final String? transactionCodePattern;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  MobileMoneyProvider({
    required this.id,
    required this.name,
    required this.code,
    this.country = 'Zimbabwe',
    this.smsPattern,
    this.transactionCodePattern,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MobileMoneyProvider.fromJson(Map<String, dynamic> json) {
    return MobileMoneyProvider(
      id: json['id'],
      name: json['name'],
      code: json['code'],
      country: json['country'] ?? 'Zimbabwe',
      smsPattern: json['sms_pattern'],
      transactionCodePattern: json['transaction_code_pattern'],
      isActive: json['is_active'] == 1,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'country': country,
      'sms_pattern': smsPattern,
      'transaction_code_pattern': transactionCodePattern,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
