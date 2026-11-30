import 'package:shared_preferences/shared_preferences.dart';

/// Tracks which SMS messages have already been imported to prevent duplicates.
///
/// Uses a hash of (date_ms + body_hash) as a unique key per SMS message.
/// Keys are persisted in SharedPreferences so they survive app restarts.
class SmsSyncTracker {
  static final SmsSyncTracker instance = SmsSyncTracker._();
  SmsSyncTracker._();

  static const _importedKeysKey = 'sms_imported_keys';
  static const _lastSyncTimestampKey = 'sms_last_sync_ms';

  // In-memory cache so we don't hit SharedPreferences on every message
  Set<String>? _keyCache;

  Future<Set<String>> _loadKeys() async {
    if (_keyCache != null) return _keyCache!;
    final prefs = await SharedPreferences.getInstance();
    _keyCache = (prefs.getStringList(_importedKeysKey) ?? []).toSet();
    return _keyCache!;
  }

  /// Returns only the SMS maps that have NOT been imported yet.
  Future<List<Map<String, dynamic>>> filterNew(
      List<Map<String, dynamic>> messages) async {
    final imported = await _loadKeys();
    return messages
        .where((sms) => !imported.contains(smsKey(sms)))
        .toList();
  }

  /// Mark a list of SMS maps as imported (persisted to SharedPreferences).
  Future<void> markImported(List<Map<String, dynamic>> messages) async {
    if (messages.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final keys = await _loadKeys();
    for (final sms in messages) {
      keys.add(smsKey(sms));
    }
    // Cap at 20 000 entries to prevent unbounded growth.
    final list = keys.toList();
    if (list.length > 20000) {
      list.removeRange(0, list.length - 20000);
      _keyCache = list.toSet();
    } else {
      _keyCache = keys;
    }
    await prefs.setStringList(_importedKeysKey, list);
  }

  /// Returns the timestamp of the last successful sync, or null if never synced.
  Future<DateTime?> getLastSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(_lastSyncTimestampKey);
    return ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }

  /// Persists the timestamp of the last successful sync.
  Future<void> updateLastSyncTime(DateTime time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastSyncTimestampKey, time.millisecondsSinceEpoch);
  }

  /// Unique key for a raw SMS map (from SmsReaderService).
  /// Uses date in milliseconds + absolute hash of body to stay compact.
  static String smsKey(Map<String, dynamic> sms) {
    final date = sms['date'] as DateTime?;
    final bodyHash = (sms['body'] as String? ?? '').hashCode.abs();
    return '${date?.millisecondsSinceEpoch ?? 0}_$bodyHash';
  }

  /// Invalidate the in-memory cache (e.g., after logout or for testing).
  void clearCache() => _keyCache = null;
}
