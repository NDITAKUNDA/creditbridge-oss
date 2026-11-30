import 'package:flutter/material.dart';

enum TransactionStatus {
  pending,
  verified,
  failed,
  processing,
}

enum TransactionType {
  sent,
  received,
  billPayment,
  airtime,
  withdrawal,
  deposit,
  other,
}

/// Parses the API Direction field which may be int (0/1/2) or string ("Unknown"/"In"/"Out").
int _parseDirection(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is String) {
    switch (value) {
      case 'In':      return 1;
      case 'Out':     return 2;
      case 'Unknown': return 0;
      default:        return int.tryParse(value) ?? 0;
    }
  }
  return 0;
}

// Maps API TransactionType enum (string or legacy int) to local enum.
// Uses [direction] (0=Unknown, 1=In, 2=Out) to resolve PeerToPeer / BankTransfer.
TransactionType _parseTransactionType(dynamic value, {int direction = 0}) {
  if (value is int) {
    // Legacy integer mapping (old API responses)
    switch (value) {
      case 1: return direction == 1 ? TransactionType.received : TransactionType.sent; // PeerToPeer
      case 2: return TransactionType.billPayment; // MerchantPayment
      case 3: return TransactionType.billPayment; // BillPayment
      case 4: return TransactionType.airtime;
      case 5: return TransactionType.withdrawal;  // CashOut
      case 6: return TransactionType.deposit;     // CashIn
      case 7: return direction == 1 ? TransactionType.deposit : TransactionType.withdrawal; // BankTransfer
      default: return TransactionType.other;
    }
  }
  if (value is String) {
    switch (value) {
      case 'PeerToPeer':
        return direction == 1 ? TransactionType.received : TransactionType.sent;
      case 'MerchantPayment': return TransactionType.billPayment;
      case 'BillPayment':     return TransactionType.billPayment;
      case 'Airtime':         return TransactionType.airtime;
      case 'CashOut':         return TransactionType.withdrawal;
      case 'CashIn':          return TransactionType.deposit;
      case 'BankTransfer':
        return direction == 1 ? TransactionType.deposit : TransactionType.withdrawal;
      case 'Fees':     return TransactionType.other;
      case 'Reversal': return TransactionType.other;
      case 'Unknown':  return TransactionType.other;
      // Legacy strings for backward compatibility
      case 'Transfer': return direction == 1 ? TransactionType.received : TransactionType.sent;
      case 'Payment':  return TransactionType.billPayment;
      case 'Received': return TransactionType.received;
      default:         return TransactionType.other;
    }
  }
  return TransactionType.other;
}

/// Converts a local [TransactionType] to the API integer enum value.
/// Unknown=0, PeerToPeer=1, MerchantPayment=2, BillPayment=3,
/// Airtime=4, CashOut=5, CashIn=6, BankTransfer=7, Fees=8, Reversal=9
int _transactionTypeToApiInt(TransactionType type) {
  switch (type) {
    case TransactionType.sent:        return 1; // PeerToPeer
    case TransactionType.received:    return 1; // PeerToPeer
    case TransactionType.billPayment: return 3; // BillPayment
    case TransactionType.airtime:     return 4; // Airtime
    case TransactionType.withdrawal:  return 5; // CashOut
    case TransactionType.deposit:     return 6; // CashIn
    case TransactionType.other:       return 0; // Unknown
  }
}

int _directionForType(TransactionType type) {
  // API enum: Unknown=0, In=1, Out=2
  switch (type) {
    case TransactionType.sent:
    case TransactionType.withdrawal:
    case TransactionType.billPayment:
    case TransactionType.airtime:
      return 2; // Out
    case TransactionType.received:
    case TransactionType.deposit:
      return 1; // In
    case TransactionType.other:
      return 0; // Unknown
  }
}

class Transaction {
  final int id;
  final int? userId;
  final int? providerId;
  final int? currencyId;
  final String description;
  final double amount;
  final String currency;
  final DateTime date;
  final TransactionType type;
  final TransactionStatus status;
  final String? recipient;
  final String? sender;
  final String? platform;
  final String? referenceNumber;
  final String? accountNumber;
  final double? balance;
  final String? externalTransactionId;
  final String? merchantName;
  final String? rawMessage;
  final DateTime createdAt;
  final DateTime? verifiedAt;

  Transaction({
    required this.id,
    this.userId,
    this.providerId,
    this.currencyId,
    required this.description,
    required this.amount,
    this.currency = 'USD',
    required this.date,
    required this.type,
    required this.status,
    this.recipient,
    this.sender,
    this.platform,
    this.referenceNumber,
    this.accountNumber,
    this.balance,
    this.externalTransactionId,
    this.merchantName,
    this.rawMessage,
    required this.createdAt,
    this.verifiedAt,
  });

  // Get status color
  Color get statusColor {
    switch (status) {
      case TransactionStatus.verified:
        return const Color(0xFF10B981);
      case TransactionStatus.pending:
        return const Color(0xFFF59E0B);
      case TransactionStatus.failed:
        return const Color(0xFFEF4444);
      case TransactionStatus.processing:
        return const Color(0xFF3B82F6);
    }
  }

  String get statusText {
    switch (status) {
      case TransactionStatus.verified: return 'Verified';
      case TransactionStatus.pending: return 'Pending';
      case TransactionStatus.failed: return 'Failed';
      case TransactionStatus.processing: return 'Processing';
    }
  }

  IconData get typeIcon {
    switch (type) {
      case TransactionType.sent: return Icons.arrow_upward;
      case TransactionType.received: return Icons.arrow_downward;
      case TransactionType.billPayment: return Icons.receipt;
      case TransactionType.airtime: return Icons.phone_android;
      case TransactionType.withdrawal: return Icons.money_off;
      case TransactionType.deposit: return Icons.account_balance_wallet;
      case TransactionType.other: return Icons.swap_horiz;
    }
  }

  String get typeText {
    switch (type) {
      case TransactionType.sent: return 'Sent Money';
      case TransactionType.received: return 'Received Money';
      case TransactionType.billPayment: return 'Bill Payment';
      case TransactionType.airtime: return 'Airtime';
      case TransactionType.withdrawal: return 'Withdrawal';
      case TransactionType.deposit: return 'Deposit';
      case TransactionType.other: return 'Other';
    }
  }

  Color get typeColor {
    switch (type) {
      case TransactionType.sent:
      case TransactionType.withdrawal:
      case TransactionType.billPayment:
      case TransactionType.airtime:
        return const Color(0xFFEF4444);
      case TransactionType.received:
      case TransactionType.deposit:
        return const Color(0xFF10B981);
      case TransactionType.other:
        return const Color(0xFF6B7280);
    }
  }

  bool get isOutgoing {
    return type == TransactionType.sent ||
        type == TransactionType.withdrawal ||
        type == TransactionType.billPayment ||
        type == TransactionType.airtime;
  }

  /// Parse from API response (PascalCase keys)
  factory Transaction.fromJson(Map<String, dynamic> json) {
    // Support both API PascalCase and local camelCase keys
    final id = json['Id'] ?? json['id'];
    final amount = json['Amount'] ?? json['amount'];
    final dateStr = json['Date'] ?? json['date'];
    final createdStr = json['CreatedDate'] ?? json['createdDate'] ?? json['createdAt'] ?? dateStr;

    return Transaction(
      id: id is int ? id : int.tryParse(id.toString()) ?? 0,
      userId: json['UserId'] ?? json['userId'],
      providerId: json['ProviderId'] ?? json['providerId'],
      currencyId: json['CurrencyId'] ?? json['currencyId'],
      description: json['MerchantName'] ?? json['merchantName'] ?? json['description'] ?? '',
      amount: (amount as num).toDouble(),
      currency: _extractCurrency(json),
      date: DateTime.parse(dateStr),
      type: _parseTransactionType(
        json['Type'] ?? json['type'] ?? 0,
        direction: _parseDirection(json['Direction'] ?? json['direction']),
      ),
      status: TransactionStatus.verified,
      recipient: json['ReceiverName'] ?? json['receiverName'] ?? json['recipient'],
      sender: json['sender'],
      platform: _extractProvider(json),
      referenceNumber: json['ReferenceNumber'] ?? json['referenceNumber'],
      accountNumber: json['AccountNumber'] ?? json['accountNumber'],
      balance: json['Balance'] != null ? (json['Balance'] as num).toDouble() : json['balance'] != null ? (json['balance'] as num).toDouble() : null,
      externalTransactionId: json['ExternalTransactionId'] ?? json['externalTransactionId'],
      merchantName: json['MerchantName'] ?? json['merchantName'],
      rawMessage: json['RawMessage'] ?? json['rawMessage'],
      createdAt: DateTime.parse(createdStr),
      verifiedAt: json['verifiedAt'] != null ? DateTime.parse(json['verifiedAt']) : null,
    );
  }

  static String _extractCurrency(Map<String, dynamic> json) {
    if (json['Currency'] is Map) return json['Currency']['Name'] ?? 'USD';
    return json['currency'] ?? 'USD';
  }

  static String? _extractProvider(Map<String, dynamic> json) {
    if (json['Provider'] is Map) return json['Provider']['Name'];
    return json['platform'];
  }

  Map<String, dynamic> toJson() {
    return {
      'Id': id,
      'Amount': amount,
      'Date': date.toIso8601String(),
      'Type': _transactionTypeToApiInt(type),
      'ReceiverName': recipient,
      'ReceiverPhone': null,
      'ReferenceNumber': referenceNumber,
      'AccountNumber': accountNumber,
      'Balance': balance ?? 0.0,
      'ExternalTransactionId': externalTransactionId,
      'MerchantName': merchantName ?? description,
      'RawMessage': rawMessage,
    };
  }

  /// Format for bulk-import API (ManipulateTransaction)
  Map<String, dynamic> toApiJson({int? apiProviderId, int? apiCurrencyId}) {
    return {
      'ProviderId': apiProviderId ?? providerId ?? 1,
      'Amount': amount,
      'CurrencyId': apiCurrencyId ?? currencyId ?? 1,
      'Date': date.toIso8601String(),
      'ReceiverName': recipient,
      'ReceiverPhone': null,
      'ReferenceNumber': referenceNumber,
      'AccountNumber': accountNumber,
      'Balance': balance ?? 0.0,
      'Type': _transactionTypeToApiInt(type),
      'Category': 0,
      'MerchantCategoryCode': 0,
      'Direction': _directionForType(type),
      'IsRecurring': false,
      'ExternalTransactionId': externalTransactionId,
      'MerchantName': merchantName ?? description,
      'RawMessage': rawMessage,
    };
  }

  Transaction copyWith({
    int? id,
    int? userId,
    int? providerId,
    int? currencyId,
    String? description,
    double? amount,
    String? currency,
    DateTime? date,
    TransactionType? type,
    TransactionStatus? status,
    String? recipient,
    String? sender,
    String? platform,
    String? referenceNumber,
    String? accountNumber,
    double? balance,
    String? externalTransactionId,
    String? merchantName,
    String? rawMessage,
    DateTime? createdAt,
    DateTime? verifiedAt,
  }) {
    return Transaction(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      providerId: providerId ?? this.providerId,
      currencyId: currencyId ?? this.currencyId,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      date: date ?? this.date,
      type: type ?? this.type,
      status: status ?? this.status,
      recipient: recipient ?? this.recipient,
      sender: sender ?? this.sender,
      platform: platform ?? this.platform,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      accountNumber: accountNumber ?? this.accountNumber,
      balance: balance ?? this.balance,
      externalTransactionId: externalTransactionId ?? this.externalTransactionId,
      merchantName: merchantName ?? this.merchantName,
      rawMessage: rawMessage ?? this.rawMessage,
      createdAt: createdAt ?? this.createdAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
    );
  }
}
