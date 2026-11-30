import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'sms_reader_service.dart';
import 'sms_permission_service.dart';
import 'sms_sync_tracker.dart';
import 'provider_api_service.dart';
import 'transaction_api_service.dart';
import 'transaction_service.dart';

/// Silently syncs new SMS transactions whenever the app starts or comes to
/// the foreground. Only messages received after the last sync are checked,
/// and already-imported messages are skipped via [SmsSyncTracker].
///
/// Usage:
///   final count = await SmsAutoSyncService.instance.syncIfNeeded(userId);
class SmsAutoSyncService {
  static final SmsAutoSyncService instance = SmsAutoSyncService._();
  SmsAutoSyncService._();

  final _tracker = SmsSyncTracker.instance;
  final _reader = SmsReaderService();
  final _permission = SmsPermissionService();
  final _providerService = ProviderApiService.instance;
  final _apiService = TransactionApiService();
  final _localService = TransactionService();

  bool _isSyncing = false;

  /// Performs an auto-sync if one is not already running.
  /// Returns the number of new transactions imported (0 if nothing to do).
  Future<int> syncIfNeeded(int userId) async {
    if (_isSyncing) return 0;
    _isSyncing = true;
    try {
      return await _sync(userId);
    } catch (e) {
      debugPrint('[AutoSync] Error: $e');
      return 0;
    } finally {
      _isSyncing = false;
    }
  }

  Future<int> _sync(int userId) async {
    final hasPermission = await _permission.hasPermission();
    if (!hasPermission) return 0;

    // Load enabled providers from prefs (same list the SMS sync screen uses)
    final providers = await _loadEnabledProviders();

    // Read SMS since last sync. Fall back to last 90 days on first run.
    final lastSync = await _tracker.getLastSyncTime();
    final now = DateTime.now();
    final startDate = lastSync ?? now.subtract(const Duration(days: 90));

    final allMessages = await _reader.readSmsInDateRange(
      startDate: startDate,
      endDate: now,
      providers: providers,
    );

    if (allMessages.isEmpty) {
      await _tracker.updateLastSyncTime(now);
      return 0;
    }

    // Filter out already-imported messages
    final newMessages = await _tracker.filterNew(allMessages);
    if (newMessages.isEmpty) {
      await _tracker.updateLastSyncTime(now);
      return 0;
    }

    // Parse locally
    final parsed = await _localService.parseSmsMessages(newMessages);
    if (parsed.isEmpty) {
      await _tracker.markImported(allMessages);
      await _tracker.updateLastSyncTime(now);
      return 0;
    }

    // Secondary in-memory dedup (compare against empty — tracker is primary)
    final unique = await _localService.removeDuplicates(parsed, []);
    if (unique.isEmpty) {
      await _tracker.markImported(allMessages);
      await _tracker.updateLastSyncTime(now);
      return 0;
    }

    // Resolve provider IDs dynamically from the API
    final providerMap = await _providerService.getProviderMap();
    final payloads = unique
        .map((tx) => tx.toApiJson(
              apiProviderId: providerMap[tx.platform?.toLowerCase()],
            ))
        .toList();

    // Bulk-import in batches of 500
    int imported = 0;
    for (var i = 0; i < payloads.length; i += 500) {
      final batch = payloads.sublist(
        i,
        (i + 500).clamp(0, payloads.length),
      );
      imported += await _apiService.bulkImport(batch);
    }

    // Mark all processed SMS (including parsed-but-duped ones) as imported
    await _tracker.markImported(allMessages);
    await _tracker.updateLastSyncTime(now);

    debugPrint('[AutoSync] Imported $imported new transactions');
    return imported;
  }

  /// Reads the list of enabled mobile money accounts from SharedPreferences.
  Future<List<SmsProvider>> _loadEnabledProviders() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList('enabled_accounts') ?? ['ecocash'];
    final result = <SmsProvider>[];
    for (final id in ids) {
      switch (id) {
        case 'ecocash':
          result.add(SmsProvider.ecocash);
          break;
        case 'cabs':
          result.add(SmsProvider.cabs);
          break;
        case 'onemoney':
          result.add(SmsProvider.onemoney);
          break;
        case 'innbucks':
          result.add(SmsProvider.innbucks);
          break;
        case 'telecash':
          result.add(SmsProvider.telecash);
          break;
      }
    }
    return result.isEmpty ? [SmsProvider.ecocash] : result;
  }
}
