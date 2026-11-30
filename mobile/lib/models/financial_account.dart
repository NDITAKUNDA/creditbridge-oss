import 'package:flutter/material.dart';

/// Represents a financial account/data source for credit scoring
class FinancialAccount {
  final String id;
  final String name;
  final FinancialAccountType type;
  final String smsSenderPattern; // Pattern to match SMS sender
  final String? iconAsset;
  final Color color;
  final bool isEnabled;
  final DateTime? lastSyncedAt;
  final int transactionCount;

  const FinancialAccount({
    required this.id,
    required this.name,
    required this.type,
    required this.smsSenderPattern,
    this.iconAsset,
    required this.color,
    this.isEnabled = false,
    this.lastSyncedAt,
    this.transactionCount = 0,
  });

  // Predefined accounts
  static const List<FinancialAccount> availableAccounts = [
    FinancialAccount(
      id: 'ecocash',
      name: 'EcoCash',
      type: FinancialAccountType.mobileMoney,
      smsSenderPattern: '4873',
      color: Color(0xFF00A651), // EcoCash green
    ),
    FinancialAccount(
      id: 'cabs',
      name: 'CABS Bank',
      type: FinancialAccountType.bank,
      smsSenderPattern: 'CABS',
      color: Color(0xFF003087), // CABS blue
    ),
    FinancialAccount(
      id: 'onemoney',
      name: 'OneMoney',
      type: FinancialAccountType.mobileMoney,
      smsSenderPattern: 'onemoney',
      color: Color(0xFFE31837), // OneMoney red
    ),
    FinancialAccount(
      id: 'innbucks',
      name: 'InnBucks',
      type: FinancialAccountType.mobileMoney,
      smsSenderPattern: 'innbucks',
      color: Color(0xFF6B21A8), // Purple
    ),
    FinancialAccount(
      id: 'telecash',
      name: 'Telecash',
      type: FinancialAccountType.mobileMoney,
      smsSenderPattern: 'telecash',
      color: Color(0xFFDC2626), // Red
    ),
  ];

  // Get icon based on account type
  IconData get icon {
    switch (type) {
      case FinancialAccountType.mobileMoney:
        return Icons.phone_android;
      case FinancialAccountType.bank:
        return Icons.account_balance;
      case FinancialAccountType.other:
        return Icons.account_balance_wallet;
    }
  }

  // Get type display text
  String get typeText {
    switch (type) {
      case FinancialAccountType.mobileMoney:
        return 'Mobile Money';
      case FinancialAccountType.bank:
        return 'Bank Account';
      case FinancialAccountType.other:
        return 'Other';
    }
  }

  FinancialAccount copyWith({
    String? id,
    String? name,
    FinancialAccountType? type,
    String? smsSenderPattern,
    String? iconAsset,
    Color? color,
    bool? isEnabled,
    DateTime? lastSyncedAt,
    int? transactionCount,
  }) {
    return FinancialAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      smsSenderPattern: smsSenderPattern ?? this.smsSenderPattern,
      iconAsset: iconAsset ?? this.iconAsset,
      color: color ?? this.color,
      isEnabled: isEnabled ?? this.isEnabled,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      transactionCount: transactionCount ?? this.transactionCount,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.index,
      'smsSenderPattern': smsSenderPattern,
      'iconAsset': iconAsset,
      'color': color.toARGB32(),
      'isEnabled': isEnabled,
      'lastSyncedAt': lastSyncedAt?.toIso8601String(),
      'transactionCount': transactionCount,
    };
  }

  factory FinancialAccount.fromJson(Map<String, dynamic> json) {
    return FinancialAccount(
      id: json['id'],
      name: json['name'],
      type: FinancialAccountType.values[json['type']],
      smsSenderPattern: json['smsSenderPattern'],
      iconAsset: json['iconAsset'],
      color: Color(json['color']),
      isEnabled: json['isEnabled'] ?? false,
      lastSyncedAt: json['lastSyncedAt'] != null
          ? DateTime.parse(json['lastSyncedAt'])
          : null,
      transactionCount: json['transactionCount'] ?? 0,
    );
  }
}

enum FinancialAccountType {
  mobileMoney,
  bank,
  other,
}
