import 'dart:convert';
import 'dart:io';

import 'package:creditbridge/models/transaction.dart';
import 'package:creditbridge/services/sms_parser_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs the parser against the shared SYNTHETIC fixtures in data/synthetic/sms-fixtures.json.
/// Run from the mobile/ folder: flutter test
void main() {
  final file = File('../data/synthetic/sms-fixtures.json');
  final fixtures = (jsonDecode(file.readAsStringSync())['fixtures'] as List).cast<Map<String, dynamic>>();
  final parser = SmsParserService();
  final receivedAt = DateTime(2026, 1, 2, 10, 15);

  test('fixtures file is present and non-empty', () {
    expect(fixtures, isNotEmpty);
  });

  for (final fx in fixtures) {
    test('parses ${fx['id']}', () async {
      final tx = await parser.parseSms(
        messageBody: fx['body'] as String,
        sender: fx['sender'] as String,
        receivedAt: receivedAt,
      );

      final expected = fx['expected'] as Map<String, dynamic>?;
      if (expected == null) {
        expect(tx, isNull, reason: 'non-transaction SMS must be ignored');
        return;
      }

      expect(tx, isNotNull);
      expect(tx!.platform, expected['platform']);
      expect(tx.type, TransactionType.values.byName(expected['type'] as String));
      expect(tx.amount, closeTo((expected['amount'] as num).toDouble(), 0.001));
      expect(tx.date, receivedAt);

      if (expected.containsKey('balance')) {
        expect(tx.balance, closeTo((expected['balance'] as num).toDouble(), 0.001));
      }
      if (expected.containsKey('reference')) {
        expect(tx.referenceNumber, expected['reference']);
      }
      if (expected.containsKey('counterparty')) {
        expect(tx.sender ?? tx.recipient, expected['counterparty']);
      }
    });
  }
}
