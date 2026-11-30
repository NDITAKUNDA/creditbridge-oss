import 'package:another_telephony/telephony.dart';

/// Supported financial providers for SMS parsing
enum SmsProvider {
  ecocash,
  cabs,
  onemoney,
  innbucks,
  telecash,
}

/// Service for reading SMS messages from the device
class SmsReaderService {
  final Telephony telephony = Telephony.instance;

  /// Check if a message belongs to a specific provider
  bool _isFromProvider(String address, String body, SmsProvider provider) {
    final lowerAddress = address.toLowerCase();
    final lowerBody = body.toLowerCase();

    switch (provider) {
      case SmsProvider.ecocash:
        return lowerAddress.contains('4873') ||
            lowerAddress.contains('ecocash') ||
            lowerBody.contains('ecocash') ||
            lowerBody.contains('approval code:') ||
            lowerBody.contains('txn id mp') ||
            lowerBody.contains('txn id ip') ||
            lowerBody.contains('mastercard:');
      case SmsProvider.cabs:
        return lowerAddress == 'cabs' ||
            lowerAddress.contains('cabs') ||
            (lowerBody.contains('account') &&
                lowerBody.contains('balance') &&
                (lowerBody.contains('credited') || lowerBody.contains('debited')));
      case SmsProvider.onemoney:
        return lowerAddress.contains('onemoney') ||
            lowerBody.contains('onemoney');
      case SmsProvider.innbucks:
        return lowerAddress.contains('innbucks') ||
            lowerBody.contains('innbucks');
      case SmsProvider.telecash:
        return lowerAddress.contains('telecash') ||
            lowerBody.contains('telecash');
    }
  }

  /// Read SMS messages from specified providers within a date range
  Future<List<Map<String, dynamic>>> readSmsInDateRange({
    required DateTime startDate,
    required DateTime endDate,
    List<SmsProvider>? providers,
  }) async {
    // Default to EcoCash only for backward compatibility
    providers ??= [SmsProvider.ecocash];

    try {
      // Get all SMS messages
      final List<SmsMessage> messages = await telephony.getInboxSms(
        columns: [SmsColumn.ADDRESS, SmsColumn.BODY, SmsColumn.DATE],
        sortOrder: [
          OrderBy(SmsColumn.DATE, sort: Sort.DESC),
        ],
      );

      // Filter messages by date range and providers
      final List<Map<String, dynamic>> filteredMessages = [];

      for (final message in messages) {
        // Get message date (convert milliseconds to DateTime)
        final messageDate = message.date != null
            ? DateTime.fromMillisecondsSinceEpoch(message.date!)
            : null;

        if (messageDate == null) continue;

        // Check if message is within date range
        if (messageDate.isBefore(startDate) ||
            messageDate.isAfter(endDate.add(const Duration(days: 1)))) {
          continue;
        }

        final address = message.address ?? '';
        final body = message.body ?? '';

        // Check if message is from any of the selected providers
        for (final provider in providers) {
          if (_isFromProvider(address, body, provider) && message.body != null) {
            filteredMessages.add({
              'sender': message.address ?? 'Unknown',
              'body': message.body!,
              'date': messageDate,
              'provider': provider.name,
            });
            break; // Don't add the same message multiple times
          }
        }
      }

      return filteredMessages;
    } catch (e) {
      throw Exception('Failed to read SMS messages: $e');
    }
  }

  /// Read all SMS messages from specified providers (no date filter)
  Future<List<Map<String, dynamic>>> readAllSmsForProviders({
    List<SmsProvider>? providers,
  }) async {
    providers ??= [SmsProvider.ecocash];

    try {
      // Get all SMS messages
      final List<SmsMessage> messages = await telephony.getInboxSms(
        columns: [SmsColumn.ADDRESS, SmsColumn.BODY, SmsColumn.DATE],
        sortOrder: [
          OrderBy(SmsColumn.DATE, sort: Sort.DESC),
        ],
      );

      final List<Map<String, dynamic>> providerMessages = [];

      for (final message in messages) {
        final address = message.address ?? '';
        final body = message.body ?? '';

        for (final provider in providers) {
          if (_isFromProvider(address, body, provider) &&
              message.body != null &&
              message.date != null) {
            providerMessages.add({
              'sender': message.address ?? 'Unknown',
              'body': message.body!,
              'date': DateTime.fromMillisecondsSinceEpoch(message.date!),
              'provider': provider.name,
            });
            break;
          }
        }
      }

      return providerMessages;
    } catch (e) {
      throw Exception('Failed to read SMS messages: $e');
    }
  }

  /// Read all EcoCash SMS messages (no date filter) - backward compatibility
  Future<List<Map<String, dynamic>>> readAllEcoCashSms() async {
    return readAllSmsForProviders(providers: [SmsProvider.ecocash]);
  }

  /// Read SMS messages from the last N days
  Future<List<Map<String, dynamic>>> readRecentSms({
    int days = 30,
    List<SmsProvider>? providers,
  }) async {
    final endDate = DateTime.now();
    final startDate = endDate.subtract(Duration(days: days));

    return await readSmsInDateRange(
      startDate: startDate,
      endDate: endDate,
      providers: providers,
    );
  }

  /// Get count of SMS messages in date range for specified providers
  Future<int> getMessageCount({
    required DateTime startDate,
    required DateTime endDate,
    List<SmsProvider>? providers,
  }) async {
    final messages = await readSmsInDateRange(
      startDate: startDate,
      endDate: endDate,
      providers: providers,
    );
    return messages.length;
  }

  /// Get count per provider in date range
  Future<Map<SmsProvider, int>> getMessageCountByProvider({
    required DateTime startDate,
    required DateTime endDate,
    List<SmsProvider>? providers,
  }) async {
    providers ??= SmsProvider.values;
    final counts = <SmsProvider, int>{};

    for (final provider in providers) {
      final messages = await readSmsInDateRange(
        startDate: startDate,
        endDate: endDate,
        providers: [provider],
      );
      counts[provider] = messages.length;
    }

    return counts;
  }
}
