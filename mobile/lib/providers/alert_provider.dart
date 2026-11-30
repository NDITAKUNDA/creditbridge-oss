import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../services/alert_service.dart';

/// Provider for managing alerts and notifications
class AlertProvider extends ChangeNotifier {
  final AlertService _alertService = AlertService();

  // State
  List<AppAlert> _alerts = [];
  AlertSettings _settings = AlertSettings();
  bool _isLoading = false;
  double? _lastKnownBalance;
  int? _lastKnownScore;

  // Getters
  List<AppAlert> get alerts => _alerts;
  List<AppAlert> get unreadAlerts => _alerts.where((a) => !a.isRead).toList();
  int get unreadCount => unreadAlerts.length;
  AlertSettings get settings => _settings;
  bool get isLoading => _isLoading;
  bool get hasUnread => unreadCount > 0;

  /// Initialize the provider
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      _settings = await _alertService.loadSettings();
      await _loadAlerts();
    } catch (e) {
      debugPrint('Error initializing alerts: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Check balance and create alert if needed
  Future<void> checkBalance(double balance, {String currency = 'USD'}) async {
    // Avoid duplicate alerts for same balance
    if (_lastKnownBalance == balance) return;
    _lastKnownBalance = balance;

    if (_alertService.shouldTriggerLowBalanceAlert(balance, _settings)) {
      // Check if we already have a recent low balance alert
      final recentAlert = _alerts.any((a) =>
          a.type == AlertType.lowBalance &&
          DateTime.now().difference(a.createdAt).inHours < 24);

      if (!recentAlert) {
        final alert = _alertService.createLowBalanceAlert(balance, currency);
        await _addAlert(alert);
      }
    }
  }

  /// Check score change and create alert if needed
  Future<void> checkScoreChange(int newScore) async {
    if (_lastKnownScore == null) {
      _lastKnownScore = newScore;
      return;
    }

    final change = newScore - _lastKnownScore!;

    if (_alertService.shouldTriggerScoreChangeAlert(change, _settings)) {
      final alert = _alertService.createScoreChangeAlert(_lastKnownScore!, newScore);
      await _addAlert(alert);
    }

    _lastKnownScore = newScore;
  }

  /// Add a new alert
  Future<void> _addAlert(AppAlert alert) async {
    _alerts.insert(0, alert);
    await _saveAlerts();
    notifyListeners();
  }

  /// Mark alert as read
  Future<void> markAsRead(String alertId) async {
    final index = _alerts.indexWhere((a) => a.id == alertId);
    if (index != -1) {
      _alerts[index] = _alerts[index].copyWith(isRead: true);
      await _saveAlerts();
      notifyListeners();
    }
  }

  /// Mark all alerts as read
  Future<void> markAllAsRead() async {
    _alerts = _alerts.map((a) => a.copyWith(isRead: true)).toList();
    await _saveAlerts();
    notifyListeners();
  }

  /// Delete an alert
  Future<void> deleteAlert(String alertId) async {
    _alerts.removeWhere((a) => a.id == alertId);
    await _saveAlerts();
    notifyListeners();
  }

  /// Clear all alerts
  Future<void> clearAllAlerts() async {
    _alerts.clear();
    await _saveAlerts();
    notifyListeners();
  }

  /// Update alert settings
  Future<void> updateSettings(AlertSettings newSettings) async {
    _settings = newSettings;
    await _alertService.saveSettings(_settings);
    notifyListeners();
  }

  /// Update low balance threshold
  Future<void> setLowBalanceThreshold(double threshold) async {
    _settings = _settings.copyWith(lowBalanceThreshold: threshold);
    await _alertService.saveSettings(_settings);
    notifyListeners();
  }

  /// Toggle low balance alerts
  Future<void> toggleLowBalanceAlerts(bool enabled) async {
    _settings = _settings.copyWith(lowBalanceEnabled: enabled);
    await _alertService.saveSettings(_settings);
    notifyListeners();
  }

  /// Toggle score change alerts
  Future<void> toggleScoreChangeAlerts(bool enabled) async {
    _settings = _settings.copyWith(scoreChangeEnabled: enabled);
    await _alertService.saveSettings(_settings);
    notifyListeners();
  }

  /// Load alerts from storage
  Future<void> _loadAlerts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final alertsJson = prefs.getString('app_alerts');
      if (alertsJson != null) {
        final List<dynamic> alertsList = json.decode(alertsJson);
        _alerts = alertsList.map((a) => AppAlert.fromJson(a)).toList();
      }
    } catch (e) {
      debugPrint('Error loading alerts: $e');
    }
  }

  /// Save alerts to storage
  Future<void> _saveAlerts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Keep only last 50 alerts
      if (_alerts.length > 50) {
        _alerts = _alerts.sublist(0, 50);
      }
      final alertsJson = json.encode(_alerts.map((a) => a.toJson()).toList());
      await prefs.setString('app_alerts', alertsJson);
    } catch (e) {
      debugPrint('Error saving alerts: $e');
    }
  }

  /// Get alerts by type
  List<AppAlert> getAlertsByType(AlertType type) {
    return _alerts.where((a) => a.type == type).toList();
  }

  /// Get recent alerts (last 7 days)
  List<AppAlert> getRecentAlerts() {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return _alerts.where((a) => a.createdAt.isAfter(cutoff)).toList();
  }
}
