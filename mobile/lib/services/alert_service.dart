import 'package:shared_preferences/shared_preferences.dart';

/// Types of alerts supported by the app
enum AlertType {
  lowBalance,
  scoreChange,
  unusualActivity,
  weeklyReport,
}

/// Represents an alert/notification
class AppAlert {
  final String id;
  final AlertType type;
  final String title;
  final String message;
  final DateTime createdAt;
  final bool isRead;
  final Map<String, dynamic>? data;

  AppAlert({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
    this.data,
  });

  AppAlert copyWith({
    String? id,
    AlertType? type,
    String? title,
    String? message,
    DateTime? createdAt,
    bool? isRead,
    Map<String, dynamic>? data,
  }) {
    return AppAlert(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      data: data ?? this.data,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.index,
      'title': title,
      'message': message,
      'createdAt': createdAt.toIso8601String(),
      'isRead': isRead,
      'data': data,
    };
  }

  factory AppAlert.fromJson(Map<String, dynamic> json) {
    return AppAlert(
      id: json['id'],
      type: AlertType.values[json['type']],
      title: json['title'],
      message: json['message'],
      createdAt: DateTime.parse(json['createdAt']),
      isRead: json['isRead'] ?? false,
      data: json['data'],
    );
  }
}

/// Alert settings configuration
class AlertSettings {
  final bool lowBalanceEnabled;
  final double lowBalanceThreshold;
  final bool scoreChangeEnabled;
  final int scoreChangeThreshold;
  final bool unusualActivityEnabled;
  final bool weeklyReportEnabled;

  AlertSettings({
    this.lowBalanceEnabled = true,
    this.lowBalanceThreshold = 100.0,
    this.scoreChangeEnabled = true,
    this.scoreChangeThreshold = 10,
    this.unusualActivityEnabled = true,
    this.weeklyReportEnabled = false,
  });

  AlertSettings copyWith({
    bool? lowBalanceEnabled,
    double? lowBalanceThreshold,
    bool? scoreChangeEnabled,
    int? scoreChangeThreshold,
    bool? unusualActivityEnabled,
    bool? weeklyReportEnabled,
  }) {
    return AlertSettings(
      lowBalanceEnabled: lowBalanceEnabled ?? this.lowBalanceEnabled,
      lowBalanceThreshold: lowBalanceThreshold ?? this.lowBalanceThreshold,
      scoreChangeEnabled: scoreChangeEnabled ?? this.scoreChangeEnabled,
      scoreChangeThreshold: scoreChangeThreshold ?? this.scoreChangeThreshold,
      unusualActivityEnabled: unusualActivityEnabled ?? this.unusualActivityEnabled,
      weeklyReportEnabled: weeklyReportEnabled ?? this.weeklyReportEnabled,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'lowBalanceEnabled': lowBalanceEnabled,
      'lowBalanceThreshold': lowBalanceThreshold,
      'scoreChangeEnabled': scoreChangeEnabled,
      'scoreChangeThreshold': scoreChangeThreshold,
      'unusualActivityEnabled': unusualActivityEnabled,
      'weeklyReportEnabled': weeklyReportEnabled,
    };
  }

  factory AlertSettings.fromJson(Map<String, dynamic> json) {
    return AlertSettings(
      lowBalanceEnabled: json['lowBalanceEnabled'] ?? true,
      lowBalanceThreshold: (json['lowBalanceThreshold'] ?? 100.0).toDouble(),
      scoreChangeEnabled: json['scoreChangeEnabled'] ?? true,
      scoreChangeThreshold: json['scoreChangeThreshold'] ?? 10,
      unusualActivityEnabled: json['unusualActivityEnabled'] ?? true,
      weeklyReportEnabled: json['weeklyReportEnabled'] ?? false,
    );
  }
}

/// Service for managing alerts and notifications
class AlertService {
  static const String _settingsKey = 'alert_settings';

  /// Check if balance triggers low balance alert
  bool shouldTriggerLowBalanceAlert(
    double currentBalance,
    AlertSettings settings,
  ) {
    return settings.lowBalanceEnabled &&
        currentBalance <= settings.lowBalanceThreshold;
  }

  /// Check if score change triggers alert
  bool shouldTriggerScoreChangeAlert(
    int scoreChange,
    AlertSettings settings,
  ) {
    return settings.scoreChangeEnabled &&
        scoreChange.abs() >= settings.scoreChangeThreshold;
  }

  /// Create a low balance alert
  AppAlert createLowBalanceAlert(double balance, String currency) {
    return AppAlert(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: AlertType.lowBalance,
      title: 'Low Balance Alert',
      message: 'Your balance has dropped to $currency ${balance.toStringAsFixed(2)}. '
          'Consider adding funds to maintain a healthy balance.',
      createdAt: DateTime.now(),
      data: {'balance': balance, 'currency': currency},
    );
  }

  /// Create a score change alert
  AppAlert createScoreChangeAlert(int oldScore, int newScore) {
    final change = newScore - oldScore;
    final isPositive = change > 0;

    return AppAlert(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: AlertType.scoreChange,
      title: isPositive ? 'Credit Score Improved!' : 'Credit Score Decreased',
      message: isPositive
          ? 'Great news! Your credit score increased by $change points to $newScore.'
          : 'Your credit score decreased by ${change.abs()} points to $newScore. '
              'Check your score details for improvement tips.',
      createdAt: DateTime.now(),
      data: {'oldScore': oldScore, 'newScore': newScore, 'change': change},
    );
  }

  /// Create an unusual activity alert
  AppAlert createUnusualActivityAlert(String description) {
    return AppAlert(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: AlertType.unusualActivity,
      title: 'Unusual Activity Detected',
      message: description,
      createdAt: DateTime.now(),
    );
  }

  /// Load alert settings from storage
  Future<AlertSettings> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsJson = prefs.getString(_settingsKey);
      if (settingsJson != null) {
        final map = _parseJsonString(settingsJson);
        return AlertSettings.fromJson(map);
      }
    } catch (e) {
      // Return defaults on error
    }
    return AlertSettings();
  }

  /// Save alert settings to storage
  Future<void> saveSettings(AlertSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_settingsKey, _toJsonString(settings.toJson()));
    } catch (e) {
      // Silently fail
    }
  }

  /// Simple JSON string conversion (avoiding dart:convert import issues)
  String _toJsonString(Map<String, dynamic> map) {
    final entries = map.entries.map((e) {
      final value = e.value;
      if (value is String) {
        return '"${e.key}":"$value"';
      } else if (value is bool || value is num) {
        return '"${e.key}":$value';
      }
      return '"${e.key}":null';
    }).join(',');
    return '{$entries}';
  }

  Map<String, dynamic> _parseJsonString(String json) {
    // Simple parser for our specific format
    final result = <String, dynamic>{};
    final content = json.substring(1, json.length - 1);
    final pairs = content.split(',');

    for (final pair in pairs) {
      final colonIndex = pair.indexOf(':');
      if (colonIndex > 0) {
        final key = pair.substring(1, colonIndex - 1);
        var value = pair.substring(colonIndex + 1);

        if (value == 'true') {
          result[key] = true;
        } else if (value == 'false') {
          result[key] = false;
        } else if (value == 'null') {
          result[key] = null;
        } else if (value.startsWith('"')) {
          result[key] = value.substring(1, value.length - 1);
        } else {
          result[key] = num.tryParse(value) ?? value;
        }
      }
    }
    return result;
  }
}
