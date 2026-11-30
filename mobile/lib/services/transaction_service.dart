import '../models/transaction.dart';
import '../services/database_service.dart';
import '../services/sms_parser_service.dart';

/// Service for managing transactions with duplicate detection,
/// filtering, balance tracking, and database operations
class TransactionService {
  final DatabaseService _db = DatabaseService();
  final SmsParserService _parser = SmsParserService();

  /// Parse multiple SMS messages and return transactions
  Future<List<Transaction>> parseSmsMessages(
    List<Map<String, dynamic>> smsMessages,
  ) async {
    final List<Transaction> transactions = [];

    for (final sms in smsMessages) {
      try {
        final transaction = await _parser.parseSms(
          messageBody: sms['body'] as String,
          sender: sms['sender'] as String,
          receivedAt: sms['date'] as DateTime,
        );

        if (transaction != null) {
          transactions.add(transaction);
        }
      } catch (e) {
        // Log parsing error but continue with other messages
        print('Error parsing SMS from ${sms['sender']}: $e');
      }
    }

    return transactions;
  }

  /// Detect and remove duplicate transactions
  /// Duplicates are identified by:
  /// 1. Same reference number
  /// 2. Same amount + date (within 1 minute) + type
  /// 3. Same amount + recipient/sender + date (within 5 minutes)
  Future<List<Transaction>> removeDuplicates(
    List<Transaction> newTransactions,
    List<Transaction> existingTransactions,
  ) async {
    final List<Transaction> uniqueTransactions = [];

    for (final newTx in newTransactions) {
      bool isDuplicate = false;

      for (final existingTx in existingTransactions) {
        // Check 1: Same reference number (most reliable)
        if (newTx.referenceNumber != null &&
            existingTx.referenceNumber != null &&
            newTx.referenceNumber == existingTx.referenceNumber) {
          isDuplicate = true;
          break;
        }

        // Check 2: Same amount, type, and date within 1 minute
        if (newTx.amount == existingTx.amount &&
            newTx.type == existingTx.type &&
            newTx.date.difference(existingTx.date).abs().inMinutes <= 1) {
          isDuplicate = true;
          break;
        }

        // Check 3: Same amount, recipient/sender, and date within 5 minutes
        if (newTx.amount == existingTx.amount &&
            newTx.date.difference(existingTx.date).abs().inMinutes <= 5) {
          // Check recipient match for sent transactions
          if (newTx.type == TransactionType.sent &&
              newTx.recipient != null &&
              existingTx.recipient != null &&
              newTx.recipient == existingTx.recipient) {
            isDuplicate = true;
            break;
          }

          // Check sender match for received transactions
          if (newTx.type == TransactionType.received &&
              newTx.sender != null &&
              existingTx.sender != null &&
              newTx.sender == existingTx.sender) {
            isDuplicate = true;
            break;
          }
        }
      }

      if (!isDuplicate) {
        uniqueTransactions.add(newTx);
      }
    }

    return uniqueTransactions;
  }

  /// Save transaction to database
  Future<void> saveTransaction(Transaction transaction, String userId) async {
    final db = await _db.database;

    final txData = {
      'id': transaction.id,
      'user_id': userId,
      'transaction_type': transaction.type.name,
      'amount': transaction.amount,
      'description': transaction.description,
      'transaction_date': transaction.date.toIso8601String(),
      'mobile_money_platform': transaction.platform,
      'recipient_number': transaction.recipient,
      'sender_number': transaction.sender,
      'reference_number': transaction.referenceNumber,
      'status': transaction.status.name,
      'source': 'SMS', // Default source for parsed transactions
      'created_at': transaction.createdAt.toIso8601String(),
      'verified_at': transaction.verifiedAt?.toIso8601String(),
    };

    await db.insert('transactions', txData);
  }

  /// Save multiple transactions in a batch
  Future<void> saveTransactions(
    List<Transaction> transactions,
    String userId,
  ) async {
    final db = await _db.database;
    final batch = db.batch();

    for (final transaction in transactions) {
      final txData = {
        'id': transaction.id,
        'user_id': userId,
        'transaction_type': transaction.type.name,
        'amount': transaction.amount,
        'description': transaction.description,
        'transaction_date': transaction.date.toIso8601String(),
        'mobile_money_platform': transaction.platform,
        'recipient_number': transaction.recipient,
        'sender_number': transaction.sender,
        'reference_number': transaction.referenceNumber,
        'status': transaction.status.name,
        'source': 'SMS',
        'created_at': transaction.createdAt.toIso8601String(),
        'verified_at': transaction.verifiedAt?.toIso8601String(),
      };

      batch.insert('transactions', txData);
    }

    await batch.commit(noResult: true);
  }

  /// Get all transactions for a user
  Future<List<Transaction>> getUserTransactions(String userId) async {
    final db = await _db.database;

    final List<Map<String, dynamic>> results = await db.query(
      'transactions',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'transaction_date DESC',
    );

    return results.map((data) => _transactionFromDb(data)).toList();
  }

  /// Get transactions with pagination
  Future<List<Transaction>> getTransactionsPaginated(
    String userId, {
    int limit = 20,
    int offset = 0,
  }) async {
    final db = await _db.database;

    final List<Map<String, dynamic>> results = await db.query(
      'transactions',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'transaction_date DESC',
      limit: limit,
      offset: offset,
    );

    return results.map((data) => _transactionFromDb(data)).toList();
  }

  /// Filter transactions by criteria
  List<Transaction> filterTransactions({
    required List<Transaction> transactions,
    TransactionType? type,
    DateTime? startDate,
    DateTime? endDate,
    String? platform,
    TransactionStatus? status,
    double? minAmount,
    double? maxAmount,
  }) {
    return transactions.where((tx) {
      // Filter by type
      if (type != null && tx.type != type) {
        return false;
      }

      // Filter by date range
      if (startDate != null && tx.date.isBefore(startDate)) {
        return false;
      }
      if (endDate != null && tx.date.isAfter(endDate)) {
        return false;
      }

      // Filter by platform
      if (platform != null && tx.platform != platform) {
        return false;
      }

      // Filter by status
      if (status != null && tx.status != status) {
        return false;
      }

      // Filter by amount range
      if (minAmount != null && tx.amount < minAmount) {
        return false;
      }
      if (maxAmount != null && tx.amount > maxAmount) {
        return false;
      }

      return true;
    }).toList();
  }

  /// Search transactions by query string
  List<Transaction> searchTransactions(
    String query,
    List<Transaction> transactions,
  ) {
    if (query.isEmpty) return transactions;

    final lowerQuery = query.toLowerCase();

    return transactions.where((tx) {
      // Search in description
      if (tx.description.toLowerCase().contains(lowerQuery)) {
        return true;
      }

      // Search in amount (convert to string)
      if (tx.amount.toString().contains(lowerQuery)) {
        return true;
      }

      // Search in recipient
      if (tx.recipient != null &&
          tx.recipient!.toLowerCase().contains(lowerQuery)) {
        return true;
      }

      // Search in sender
      if (tx.sender != null && tx.sender!.toLowerCase().contains(lowerQuery)) {
        return true;
      }

      // Search in reference number
      if (tx.referenceNumber != null &&
          tx.referenceNumber!.toLowerCase().contains(lowerQuery)) {
        return true;
      }

      // Search in platform
      if (tx.platform != null &&
          tx.platform!.toLowerCase().contains(lowerQuery)) {
        return true;
      }

      return false;
    }).toList();
  }

  /// Calculate total balance from transactions
  double calculateBalance(List<Transaction> transactions) {
    double balance = 0.0;

    for (final tx in transactions) {
      // Only include verified transactions
      if (tx.status != TransactionStatus.verified) {
        continue;
      }

      switch (tx.type) {
        case TransactionType.received:
        case TransactionType.deposit:
          balance += tx.amount;
          break;
        case TransactionType.sent:
        case TransactionType.billPayment:
        case TransactionType.airtime:
        case TransactionType.withdrawal:
          balance -= tx.amount;
          break;
        case TransactionType.other:
          // Don't affect balance for unknown types
          break;
      }
    }

    return balance;
  }

  /// Calculate income (money received)
  double calculateIncome(List<Transaction> transactions) {
    return transactions
        .where((tx) =>
            tx.status == TransactionStatus.verified &&
            (tx.type == TransactionType.received ||
                tx.type == TransactionType.deposit))
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  /// Calculate expenses (money sent)
  double calculateExpenses(List<Transaction> transactions) {
    return transactions
        .where((tx) =>
            tx.status == TransactionStatus.verified &&
            (tx.type == TransactionType.sent ||
                tx.type == TransactionType.billPayment ||
                tx.type == TransactionType.airtime ||
                tx.type == TransactionType.withdrawal))
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  /// Get transaction summary by type
  Map<TransactionType, double> getTransactionSummaryByType(
    List<Transaction> transactions,
  ) {
    final Map<TransactionType, double> summary = {};

    for (final tx in transactions) {
      if (tx.status == TransactionStatus.verified) {
        summary[tx.type] = (summary[tx.type] ?? 0.0) + tx.amount;
      }
    }

    return summary;
  }

  /// Get transaction summary by platform
  Map<String, double> getTransactionSummaryByPlatform(
    List<Transaction> transactions,
  ) {
    final Map<String, double> summary = {};

    for (final tx in transactions) {
      if (tx.status == TransactionStatus.verified && tx.platform != null) {
        summary[tx.platform!] =
            (summary[tx.platform!] ?? 0.0) + tx.amount.abs();
      }
    }

    return summary;
  }

  /// Get transactions grouped by date (for monthly/weekly views)
  Map<String, List<Transaction>> groupTransactionsByDate(
    List<Transaction> transactions, {
    String groupBy = 'day', // 'day', 'week', 'month'
  }) {
    final Map<String, List<Transaction>> grouped = {};

    for (final tx in transactions) {
      String key;

      switch (groupBy) {
        case 'month':
          key = '${tx.date.year}-${tx.date.month.toString().padLeft(2, '0')}';
          break;
        case 'week':
          final weekStart = tx.date.subtract(Duration(days: tx.date.weekday - 1));
          key = '${weekStart.year}-${weekStart.month.toString().padLeft(2, '0')}-${weekStart.day.toString().padLeft(2, '0')}';
          break;
        case 'day':
        default:
          key = '${tx.date.year}-${tx.date.month.toString().padLeft(2, '0')}-${tx.date.day.toString().padLeft(2, '0')}';
          break;
      }

      if (!grouped.containsKey(key)) {
        grouped[key] = [];
      }
      grouped[key]!.add(tx);
    }

    return grouped;
  }

  /// Update transaction status
  Future<void> updateTransactionStatus(
    String transactionId,
    TransactionStatus newStatus,
  ) async {
    final db = await _db.database;

    await db.update(
      'transactions',
      {
        'status': newStatus.name,
        if (newStatus == TransactionStatus.verified)
          'verified_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [transactionId],
    );
  }

  /// Update transaction details (for manual correction)
  Future<void> updateTransaction(Transaction transaction) async {
    final db = await _db.database;

    final txData = {
      'transaction_type': transaction.type.name,
      'amount': transaction.amount,
      'description': transaction.description,
      'transaction_date': transaction.date.toIso8601String(),
      'mobile_money_platform': transaction.platform,
      'recipient_number': transaction.recipient,
      'sender_number': transaction.sender,
      'reference_number': transaction.referenceNumber,
      'status': transaction.status.name,
      'verified_at': transaction.verifiedAt?.toIso8601String(),
    };

    await db.update(
      'transactions',
      txData,
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  /// Delete transaction
  Future<void> deleteTransaction(String transactionId) async {
    final db = await _db.database;

    await db.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [transactionId],
    );
  }

  /// Create manual transaction
  Future<Transaction> createManualTransaction({
    required String userId,
    required double amount,
    required TransactionType type,
    required DateTime date,
    String? description,
    String? platform,
    String? recipient,
    String? sender,
    String? referenceNumber,
  }) async {
    final transaction = Transaction(
      id: DateTime.now().millisecondsSinceEpoch,
      description: description ?? _generateDescription(type, recipient, sender),
      amount: amount,
      date: date,
      type: type,
      status: TransactionStatus.verified, // Manual transactions are pre-verified
      recipient: recipient,
      sender: sender,
      platform: platform,
      referenceNumber: referenceNumber,
      createdAt: DateTime.now(),
      verifiedAt: DateTime.now(),
    );

    // Save to database with manual source
    final db = await _db.database;
    final txData = {
      'id': transaction.id,
      'user_id': userId,
      'transaction_type': transaction.type.name,
      'amount': transaction.amount,
      'description': transaction.description,
      'transaction_date': transaction.date.toIso8601String(),
      'mobile_money_platform': transaction.platform,
      'recipient_number': transaction.recipient,
      'sender_number': transaction.sender,
      'reference_number': transaction.referenceNumber,
      'status': transaction.status.name,
      'source': 'MANUAL',
      'created_at': transaction.createdAt.toIso8601String(),
      'verified_at': transaction.verifiedAt?.toIso8601String(),
    };

    await db.insert('transactions', txData);

    return transaction;
  }

  /// Helper: Convert database row to Transaction model
  Transaction _transactionFromDb(Map<String, dynamic> data) {
    return Transaction(
      id: data['id'] as int,
      description: data['description'] as String,
      amount: (data['amount'] as num).toDouble(),
      date: DateTime.parse(data['transaction_date'] as String),
      type: TransactionType.values.firstWhere(
        (e) => e.name == data['transaction_type'],
        orElse: () => TransactionType.other,
      ),
      status: TransactionStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => TransactionStatus.pending,
      ),
      recipient: data['recipient_number'] as String?,
      sender: data['sender_number'] as String?,
      platform: data['mobile_money_platform'] as String?,
      referenceNumber: data['reference_number'] as String?,
      createdAt: DateTime.parse(data['created_at'] as String),
      verifiedAt: data['verified_at'] != null
          ? DateTime.parse(data['verified_at'] as String)
          : null,
    );
  }

  /// Helper: Generate description for transaction
  String _generateDescription(
    TransactionType type,
    String? recipient,
    String? sender,
  ) {
    switch (type) {
      case TransactionType.sent:
        return recipient != null ? 'Sent to $recipient' : 'Money sent';
      case TransactionType.received:
        return sender != null ? 'Received from $sender' : 'Money received';
      case TransactionType.billPayment:
        return 'Bill payment';
      case TransactionType.airtime:
        return 'Airtime purchase';
      case TransactionType.withdrawal:
        return 'Cash withdrawal';
      case TransactionType.deposit:
        return 'Cash deposit';
      case TransactionType.other:
        return 'Transaction';
    }
  }
}
