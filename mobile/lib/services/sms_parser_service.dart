import '../models/transaction.dart';

class SmsParserService {
  Future<Transaction?> parseSms({
    required String messageBody,
    required String sender,
    required DateTime receivedAt,
  }) async {
    final provider = _detectProvider(sender, messageBody);

    if (provider == null) {
      return await _fallbackParsing(messageBody, receivedAt);
    }

    switch (provider) {
      case 'EcoCash':
        return _parseEcoCash(messageBody, receivedAt);
      case 'CABS':
        return _parseCABS(messageBody, receivedAt);
      case 'OneMoney':
        return _parseOneMoney(messageBody, receivedAt);
      case 'InnBucks':
        return _parseInnBucks(messageBody, receivedAt);
      case 'Telecash':
        return _parseTelecash(messageBody, receivedAt);
      default:
        return await _fallbackParsing(messageBody, receivedAt);
    }
  }

  String? _detectProvider(String sender, String messageBody) {
    final lowerSender = sender.toLowerCase();
    final lowerBody = messageBody.toLowerCase();

    if (lowerSender.contains('4873') ||
        lowerSender.contains('ecocash') ||
        lowerBody.contains('ecocash') ||
        lowerBody.contains('approval code:') ||
        lowerBody.contains('txn id mp') ||
        lowerBody.contains('txn id ip')) {
      return 'EcoCash';
    }
    if (lowerSender == 'cabs' ||
        lowerSender.contains('cabs') ||
        (lowerBody.contains('account') && lowerBody.contains('balance') &&
         (lowerBody.contains('credited') || lowerBody.contains('debited')))) {
      return 'CABS';
    }
    if (lowerSender.contains('onemoney') || lowerBody.contains('onemoney')) {
      return 'OneMoney';
    }
    if (lowerSender.contains('innbucks') || lowerBody.contains('innbucks')) {
      return 'InnBucks';
    }
    if (lowerSender.contains('telecash') || lowerBody.contains('telecash')) {
      return 'Telecash';
    }

    return null;
  }

  /// Extracts wallet/account balance from any EcoCash message.
  /// Handles: "New wallet balance: USD 38.66", "New balance is USD37.16", "New balance: USD40.16"
  static double? _extractEcoCashBalance(String message) {
    final match = RegExp(
      r'[Nn]ew (?:wallet )?balance(?:\s+is)?:?\s*USD\s*([\d,]+\.?\d*)',
    ).firstMatch(message);
    if (match != null) {
      return double.tryParse(match.group(1)!.replaceAll(',', ''));
    }
    return null;
  }

  Transaction? _parseEcoCash(String message, DateTime receivedAt) {
    try {
      TransactionType transactionType = TransactionType.other;
      double amount = 0.0;
      String? recipientName;
      String? senderName;
      String? referenceNumber;
      String description = message;

      if (message.contains('from') && message.contains('Approval Code')) {
        transactionType = TransactionType.received;

        final amountMatch = RegExp(r'USD\s*([\d,]+\.?\d*)').firstMatch(message);
        if (amountMatch != null) {
          amount = double.tryParse(amountMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
        }

        final senderMatch = RegExp(r'from\s+(.+?)\s+Approval Code', caseSensitive: false).firstMatch(message);
        if (senderMatch != null) {
          senderName = senderMatch.group(1)!.trim();
          description = 'Received from $senderName';
        }

        final approvalMatch = RegExp(r'Approval Code:\s*([A-Z0-9]+(?:\.[A-Z0-9]+)*)').firstMatch(message);
        if (approvalMatch != null) referenceNumber = approvalMatch.group(1);
      }
      else if (message.contains('sent to') && message.contains('Approval Code')) {
        transactionType = TransactionType.sent;

        final amountMatch = RegExp(r'USD\s*([\d,]+\.?\d*)').firstMatch(message);
        if (amountMatch != null) {
          amount = double.tryParse(amountMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
        }

        final recipientMatch = RegExp(r'sent to\s+(.+?)\s+Approval Code', caseSensitive: false).firstMatch(message);
        if (recipientMatch != null) {
          recipientName = recipientMatch.group(1)!.trim();
          description = 'Sent to $recipientName';
        }

        final approvalMatch = RegExp(r'Approval Code:\s*([A-Z0-9]+(?:\.[A-Z0-9]+)*)').firstMatch(message);
        if (approvalMatch != null) referenceNumber = approvalMatch.group(1);
      }
      else if (message.contains('paid to') && message.contains('Merchant') && message.contains('Txn ID')) {
        transactionType = TransactionType.billPayment;

        final amountMatch = RegExp(r'USD\s*([\d,]+\.?\d*)').firstMatch(message);
        if (amountMatch != null) {
          amount = double.tryParse(amountMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
        }

        final merchantMatch = RegExp(r'paid to\s+(.+?)\s+Merchant', caseSensitive: false).firstMatch(message);
        if (merchantMatch != null) {
          recipientName = merchantMatch.group(1)!.trim();
          description = 'Payment to $recipientName';
        }

        final txnMatch = RegExp(r'Txn ID\s+([A-Z0-9]+(?:\.[A-Z0-9]+)*)').firstMatch(message);
        if (txnMatch != null) referenceNumber = txnMatch.group(1);
      }
      // Pattern 4: Mastercard Payment - "Mastercard: USDX paid to MERCHANT... Txn ID IP..."
      else if (message.contains('Mastercard:') && message.contains('paid to')) {
        transactionType = TransactionType.billPayment;

        final amountMatch = RegExp(r'USD\s*([\d,]+\.?\d*)').firstMatch(message);
        if (amountMatch != null) {
          amount = double.tryParse(amountMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
        }

        final merchantMatch = RegExp(r'paid to\s+(.+?)\s+(?:Txn ID|[A-Z]{3}\.)', caseSensitive: false).firstMatch(message);
        if (merchantMatch != null) {
          recipientName = merchantMatch.group(1)!.trim();
          description = 'Mastercard: $recipientName';
        }

        final txnMatch = RegExp(r'Txn ID\s+([A-Z0-9]+(?:\.[A-Z0-9]+)*)').firstMatch(message);
        if (txnMatch != null) referenceNumber = txnMatch.group(1);
      }
      // Pattern 5: Generic "paid to" with Txn ID
      else if (message.contains('paid to') && message.contains('Txn ID')) {
        transactionType = TransactionType.billPayment;

        final amountMatch = RegExp(r'USD\s*([\d,]+\.?\d*)').firstMatch(message);
        if (amountMatch != null) {
          amount = double.tryParse(amountMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
        }

        final merchantMatch = RegExp(r'paid to\s+(.+?)(?:\s+Txn ID|\.)').firstMatch(message);
        if (merchantMatch != null) {
          recipientName = merchantMatch.group(1)!.trim();
          description = 'Payment to $recipientName';
        }

        final txnMatch = RegExp(r'Txn ID\s+([A-Z0-9]+(?:\.[A-Z0-9]+)*)').firstMatch(message);
        if (txnMatch != null) referenceNumber = txnMatch.group(1);
      }
      // Pattern 6: "received" keyword (older/alternate EcoCash formats without Approval Code)
      else if (message.toLowerCase().contains('received')) {
        transactionType = TransactionType.received;

        final amountMatch = RegExp(r'USD\s*([\d,]+\.?\d*)').firstMatch(message);
        if (amountMatch != null) {
          amount = double.tryParse(amountMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
        }

        final senderMatch = RegExp(r'from\s+(.+?)(?:\.|New|$)', caseSensitive: false).firstMatch(message);
        if (senderMatch != null) {
          senderName = senderMatch.group(1)!.trim();
          description = 'Received from $senderName';
        } else {
          description = 'Money received';
        }

        final txnMatch = RegExp(r'(?:Txn ID|TxnID|Transaction ID):?\s*([A-Z0-9]+(?:\.[A-Z0-9]+)*)').firstMatch(message);
        if (txnMatch != null) referenceNumber = txnMatch.group(1);
      }

      if (amount > 0) {
        return Transaction(
          id: DateTime.now().millisecondsSinceEpoch,
          description: description,
          amount: amount,
          date: receivedAt,
          type: transactionType,
          status: TransactionStatus.verified,
          recipient: recipientName,
          sender: senderName,
          platform: 'EcoCash',
          referenceNumber: referenceNumber,
          balance: _extractEcoCashBalance(message),
          createdAt: DateTime.now(),
        );
      }
    } catch (e) {
      // Silent error - just return null
    }

    return null;
  }

  // Parse CABS Bank SMS
  Transaction? _parseCABS(String message, DateTime receivedAt) {
    try {
      /* CABS Bank SMS patterns:
       * 1. Salary Credit: "Your account ****8726 has been credited with salary of USD154.00 . New balance: USD347.15 . Buy airtime..."
       * 2. Debit: "Account ****8726 has been debited with USD60.00 . New balance: USD284.75 . Send USD Cash locally via EezySend."
       * 3. Credit (generic): "Your account ****8726 has been credited with USD100.00 . New balance: USD500.00 ."
       */

      TransactionType transactionType = TransactionType.other;
      double amount = 0.0;
      String currency = 'USD';
      String? accountNumber;
      double? balance;
      String description = message;
      String? referenceNumber;

      // Extract account number (masked format ****XXXX)
      final accountMatch = RegExp(r'\*{3,4}(\d{4})').firstMatch(message);
      if (accountMatch != null) {
        accountNumber = '****${accountMatch.group(1)}';
      }

      // Detect currency and extract amount
      // Pattern: "USD154.00" or "ZWL1000.00"
      final currencyAmountMatch = RegExp(r'(USD|ZWL|ZIG)\s*([\d,]+\.?\d*)').firstMatch(message);
      if (currencyAmountMatch != null) {
        currency = currencyAmountMatch.group(1)!;
        amount = double.tryParse(currencyAmountMatch.group(2)!.replaceAll(',', '')) ?? 0.0;
      }

      // Extract balance
      final balanceMatch = RegExp(r'[Nn]ew balance:?\s*(USD|ZWL|ZIG)\s*([\d,]+\.?\d*)').firstMatch(message);
      if (balanceMatch != null) {
        balance = double.tryParse(balanceMatch.group(2)!.replaceAll(',', '')) ?? 0.0;
      }

      // Determine transaction type
      if (message.contains('credited')) {
        transactionType = TransactionType.deposit; // CashIn — bank account credit
        if (message.toLowerCase().contains('salary')) {
          description = 'Salary Credit';
        } else {
          description = 'Account Credit';
        }
      } else if (message.contains('debited')) {
        transactionType = TransactionType.withdrawal; // CashOut — bank account debit
        description = 'Account Debit';
      }

      // Generate a pseudo reference from account and date
      referenceNumber = 'CABS${receivedAt.millisecondsSinceEpoch}';

      if (amount > 0) {
        return Transaction(
          id: DateTime.now().millisecondsSinceEpoch,
          description: description,
          amount: amount,
          currency: currency,
          date: receivedAt,
          type: transactionType,
          status: TransactionStatus.verified,
          platform: 'CABS',
          referenceNumber: referenceNumber,
          accountNumber: accountNumber,
          balance: balance,
          createdAt: DateTime.now(),
        );
      }
    } catch (e) {
      // Silent error - just return null
    }

    return null;
  }

  // Parse OneMoney SMS
  Transaction? _parseOneMoney(String message, DateTime receivedAt) {
    try {
      // OneMoney patterns:
      // "Transfer of $10.00 to 0771234567 successful. New balance: $50.00. TxnID: OM123456"
      // "You received $20.00 from 0779876543. New balance: $70.00. TxnID: OM789012"
      // "Airtime purchase $5.00 successful. New balance: $45.00. TxnID: OM345678"

      TransactionType transactionType = TransactionType.other;
      double amount = 0.0;
      String? recipientNumber;
      String? senderNumber;
      String? referenceNumber;
      String description = message;

      // Extract transaction type and amount
      if (message.contains('Transfer')) {
        transactionType = TransactionType.sent;
        final transferMatch = RegExp(r'Transfer\s+of\s+\$?([\d,]+\.?\d*)').firstMatch(message);
        if (transferMatch != null) {
          amount = double.tryParse(transferMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
        }

        final recipientMatch = RegExp(r'to\s+(\d{10})').firstMatch(message);
        if (recipientMatch != null) {
          recipientNumber = recipientMatch.group(1);
          description = 'Sent to $recipientNumber';
        }
      } else if (message.contains('received')) {
        transactionType = TransactionType.received;
        final receivedMatch = RegExp(r'received\s+\$?([\d,]+\.?\d*)').firstMatch(message);
        if (receivedMatch != null) {
          amount = double.tryParse(receivedMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
        }

        final senderMatch = RegExp(r'from\s+(\d{10})').firstMatch(message);
        if (senderMatch != null) {
          senderNumber = senderMatch.group(1);
          description = 'Received from $senderNumber';
        }
      } else if (message.contains('Airtime')) {
        transactionType = TransactionType.airtime;
        final airtimeMatch = RegExp(r'Airtime\s+purchase\s+\$?([\d,]+\.?\d*)').firstMatch(message);
        if (airtimeMatch != null) {
          amount = double.tryParse(airtimeMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
        }
        description = 'Airtime purchase';
      }

      // Extract reference
      final refMatch = RegExp(r'TxnID:\s*([A-Z0-9]+)').firstMatch(message);
      if (refMatch != null) {
        referenceNumber = refMatch.group(1);
      }

      // Extract balance
      final balanceMatch = RegExp(r'[Nn]ew balance:\s*\$?([\d,]+\.?\d*)').firstMatch(message);
      final balance = balanceMatch != null
          ? double.tryParse(balanceMatch.group(1)!.replaceAll(',', ''))
          : null;

      if (amount > 0) {
        return Transaction(
          id: DateTime.now().millisecondsSinceEpoch,
          description: description,
          amount: amount,
          date: receivedAt,
          type: transactionType,
          status: TransactionStatus.verified,
          recipient: recipientNumber,
          sender: senderNumber,
          platform: 'OneMoney',
          referenceNumber: referenceNumber,
          balance: balance,
          createdAt: DateTime.now(),
        );
      }
    } catch (e) {
      // Silent error
    }

    return null;
  }

  // Parse InnBucks SMS
  Transaction? _parseInnBucks(String message, DateTime receivedAt) {
    try {
      TransactionType transactionType = TransactionType.other;
      double amount = 0.0;
      String description = message;

      final amountMatch = RegExp(r'(?:USD|ZWL|\$)\s*([\d,]+\.?\d*)').firstMatch(message);
      if (amountMatch != null) {
        amount = double.tryParse(amountMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
      }

      final lowerMsg = message.toLowerCase();
      if (lowerMsg.contains('sent') || lowerMsg.contains('transfer')) {
        transactionType = TransactionType.sent;
        description = 'Money sent';
      } else if (lowerMsg.contains('received')) {
        transactionType = TransactionType.received;
        description = 'Money received';
      } else if (lowerMsg.contains('airtime')) {
        transactionType = TransactionType.airtime;
        description = 'Airtime purchase';
      } else if (lowerMsg.contains('payment') || lowerMsg.contains('paid')) {
        transactionType = TransactionType.billPayment;
        description = 'Bill payment';
      }

      // Extract balance
      final balanceMatch = RegExp(
        r'(?:[Nn]ew\s+)?[Bb]alance(?:\s+is)?:?\s*(?:USD|ZWL|\$)?\s*([\d,]+\.?\d*)',
      ).firstMatch(message);
      final balance = balanceMatch != null
          ? double.tryParse(balanceMatch.group(1)!.replaceAll(',', ''))
          : null;

      if (amount > 0) {
        return Transaction(
          id: DateTime.now().millisecondsSinceEpoch,
          description: description,
          amount: amount,
          date: receivedAt,
          type: transactionType,
          status: TransactionStatus.verified,
          platform: 'InnBucks',
          balance: balance,
          createdAt: DateTime.now(),
        );
      }
    } catch (e) {
      // Silent error
    }

    return null;
  }

  // Parse Telecash SMS
  Transaction? _parseTelecash(String message, DateTime receivedAt) {
    try {
      TransactionType transactionType = TransactionType.other;
      double amount = 0.0;
      String description = message;

      final amountMatch = RegExp(r'(?:USD|ZWL|\$)\s*([\d,]+\.?\d*)').firstMatch(message);
      if (amountMatch != null) {
        amount = double.tryParse(amountMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
      }

      final lowerMsg = message.toLowerCase();
      if (lowerMsg.contains('sent') || lowerMsg.contains('transfer')) {
        transactionType = TransactionType.sent;
        description = 'Money sent';
      } else if (lowerMsg.contains('received')) {
        transactionType = TransactionType.received;
        description = 'Money received';
      } else if (lowerMsg.contains('airtime')) {
        transactionType = TransactionType.airtime;
        description = 'Airtime purchase';
      }

      // Extract balance
      final balanceMatch = RegExp(
        r'(?:[Nn]ew\s+)?[Bb]alance(?:\s+is)?:?\s*(?:USD|ZWL|\$)?\s*([\d,]+\.?\d*)',
      ).firstMatch(message);
      final balance = balanceMatch != null
          ? double.tryParse(balanceMatch.group(1)!.replaceAll(',', ''))
          : null;

      if (amount > 0) {
        return Transaction(
          id: DateTime.now().millisecondsSinceEpoch,
          description: description,
          amount: amount,
          date: receivedAt,
          type: transactionType,
          status: TransactionStatus.verified,
          platform: 'Telecash',
          balance: balance,
          createdAt: DateTime.now(),
        );
      }
    } catch (e) {
      // Silent error
    }

    return null;
  }

  // Fallback NLP-like parsing for unknown formats
  Future<Transaction?> _fallbackParsing(String message, DateTime receivedAt) async {
    try {
      // Extract any currency amount
      final amountMatch = RegExp(r'(?:USD|ZWL|\$)\s*([\d,]+\.?\d*)').firstMatch(message);
      if (amountMatch == null) return null;

      final amount = double.tryParse(amountMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
      if (amount <= 0) return null;

      // Detect transaction type from keywords
      TransactionType transactionType = TransactionType.other;
      String description = message;
      final lowerMessage = message.toLowerCase();

      if (lowerMessage.contains('sent') || lowerMessage.contains('transfer')) {
        transactionType = TransactionType.sent;
        description = 'Money sent';
      } else if (lowerMessage.contains('received')) {
        transactionType = TransactionType.received;
        description = 'Money received';
      } else if (lowerMessage.contains('airtime')) {
        transactionType = TransactionType.airtime;
        description = 'Airtime purchase';
      } else if (lowerMessage.contains('payment') || lowerMessage.contains('paid') || lowerMessage.contains('bill')) {
        transactionType = TransactionType.billPayment;
        description = 'Bill payment';
      }

      return Transaction(
        id: DateTime.now().millisecondsSinceEpoch,
        description: description,
        amount: amount,
        date: receivedAt,
        type: transactionType,
        status: TransactionStatus.pending,
        platform: 'Unknown',
        createdAt: DateTime.now(),
      );
    } catch (e) {
      return null;
    }
  }

  // Categorize transaction type (helper for manual entry)
  TransactionType categorizeTransaction(String message) {
    final lowerMessage = message.toLowerCase();

    if (lowerMessage.contains('sent') || lowerMessage.contains('transfer')) {
      return TransactionType.sent;
    } else if (lowerMessage.contains('received')) {
      return TransactionType.received;
    } else if (lowerMessage.contains('airtime')) {
      return TransactionType.airtime;
    } else if (lowerMessage.contains('payment') || lowerMessage.contains('paid')) {
      return TransactionType.billPayment;
    } else if (lowerMessage.contains('withdrawal')) {
      return TransactionType.withdrawal;
    } else if (lowerMessage.contains('deposit')) {
      return TransactionType.deposit;
    } else {
      return TransactionType.other;
    }
  }
}
