import 'package:flutter/material.dart';

enum NotificationType {
  scoreUpdate,
  transactionAlert,
  documentVerified,
  documentRejected,
  systemUpdate,
  reminder,
  achievement,
}

NotificationType _parseNotificationType(dynamic value) {
  if (value is int) {
    if (value < NotificationType.values.length) {
      return NotificationType.values[value];
    }
    return NotificationType.systemUpdate;
  }
  if (value is String) {
    switch (value) {
      case 'ScoreUpdate': return NotificationType.scoreUpdate;
      case 'TransactionAlert': return NotificationType.transactionAlert;
      case 'DocumentVerified': return NotificationType.documentVerified;
      case 'DocumentRejected': return NotificationType.documentRejected;
      case 'SystemUpdate': return NotificationType.systemUpdate;
      case 'Reminder': return NotificationType.reminder;
      case 'Achievement': return NotificationType.achievement;
      default: return NotificationType.systemUpdate;
    }
  }
  return NotificationType.systemUpdate;
}

class AppNotification {
  final int id;
  final int userId;
  final String title;
  final String message;
  final NotificationType type;
  final DateTime createdAt;
  final bool isRead;
  final DateTime? readAt;

  AppNotification({
    required this.id,
    this.userId = 0,
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
    this.isRead = false,
    this.readAt,
  });

  // Get icon for notification type
  IconData get icon {
    switch (type) {
      case NotificationType.scoreUpdate:
        return Icons.trending_up;
      case NotificationType.transactionAlert:
        return Icons.receipt_long;
      case NotificationType.documentVerified:
        return Icons.check_circle;
      case NotificationType.documentRejected:
        return Icons.cancel;
      case NotificationType.systemUpdate:
        return Icons.info;
      case NotificationType.reminder:
        return Icons.notifications_active;
      case NotificationType.achievement:
        return Icons.emoji_events;
    }
  }

  Color get color {
    switch (type) {
      case NotificationType.scoreUpdate:
        return const Color(0xFF10B981);
      case NotificationType.transactionAlert:
        return const Color(0xFF3B82F6);
      case NotificationType.documentVerified:
        return const Color(0xFF10B981);
      case NotificationType.documentRejected:
        return const Color(0xFFEF4444);
      case NotificationType.systemUpdate:
        return const Color(0xFF2563EB);
      case NotificationType.reminder:
        return const Color(0xFFF59E0B);
      case NotificationType.achievement:
        return const Color(0xFFFBBF24);
    }
  }

  String get typeName {
    switch (type) {
      case NotificationType.scoreUpdate:
        return 'Score Update';
      case NotificationType.transactionAlert:
        return 'Transaction';
      case NotificationType.documentVerified:
        return 'Document Verified';
      case NotificationType.documentRejected:
        return 'Document Rejected';
      case NotificationType.systemUpdate:
        return 'System Update';
      case NotificationType.reminder:
        return 'Reminder';
      case NotificationType.achievement:
        return 'Achievement';
    }
  }

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()}w ago';
    } else {
      return '${(difference.inDays / 30).floor()}mo ago';
    }
  }

  AppNotification copyWith({
    int? id,
    int? userId,
    String? title,
    String? message,
    NotificationType? type,
    DateTime? createdAt,
    bool? isRead,
    DateTime? readAt,
  }) {
    return AppNotification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['Id'] ?? json['id'],
      userId: json['UserId'] ?? json['userId'] ?? 0,
      title: json['Title'] ?? json['title'] ?? '',
      message: json['Message'] ?? json['message'] ?? '',
      type: _parseNotificationType(json['Type'] ?? json['type']),
      createdAt: DateTime.parse(
          json['CreatedDate'] ?? json['createdDate'] ?? json['createdAt'] ?? DateTime.now().toIso8601String()),
      isRead: json['IsRead'] ?? json['isRead'] ?? false,
      readAt: json['ReadAt'] != null
          ? DateTime.tryParse(json['ReadAt'])
          : json['readAt'] != null
              ? DateTime.tryParse(json['readAt'])
              : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'Id': id,
      'UserId': userId,
      'Title': title,
      'Message': message,
      'Type': type.index,
      'IsRead': isRead,
      'ReadAt': readAt?.toIso8601String(),
      'CreatedDate': createdAt.toIso8601String(),
    };
  }
}
