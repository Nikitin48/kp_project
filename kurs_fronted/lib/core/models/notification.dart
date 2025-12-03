import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/utils/json_parser.dart';

/// Модель уведомления
class Notification extends Equatable {
  final int id;
  final int userId; // ID пользователя, которому адресовано уведомление
  final String title;
  final String message;
  final String type; // 'application_status', 'game_reminder', 'result', 'system'
  final bool isRead;
  final DateTime createdAt;
  final Map<String, dynamic>? metadata; // Дополнительные данные (ID заявки, игры и т.д.)

  const Notification({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.metadata,
  });

  factory Notification.fromJson(Map<String, dynamic> json) {
    return Notification(
      id: JsonParser.parseInt(json['notification_id'] ?? json['id']),
      userId: JsonParser.parseInt(json['user_id'] ?? json['user']),
      title: JsonParser.parseString(json['title']),
      message: JsonParser.parseString(json['message']),
      type: JsonParser.parseString(json['type']),
      isRead: JsonParser.parseBool(json['is_read']),
      createdAt: JsonParser.parseDateTime(json['created_at']) ?? DateTime.now(),
      metadata: json['metadata'] != null 
          ? Map<String, dynamic>.from(json['metadata'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id > 0) 'notification_id': id,
      'user_id': userId,
      'title': title,
      'message': message,
      'type': type,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
      if (metadata != null) 'metadata': metadata,
    };
  }

  Notification copyWith({
    int? id,
    int? userId,
    String? title,
    String? message,
    String? type,
    bool? isRead,
    DateTime? createdAt,
    Map<String, dynamic>? metadata,
  }) {
    return Notification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      metadata: metadata ?? this.metadata,
    );
  }

  /// Получить иконку для типа уведомления
  String get iconName {
    switch (type) {
      case 'application_status':
        return 'description';
      case 'game_reminder':
        return 'schedule';
      case 'result':
        return 'emoji_events';
      case 'system':
        return 'info';
      default:
        return 'notifications';
    }
  }

  /// Получить цвет для типа уведомления
  String get colorName {
    switch (type) {
      case 'application_status':
        return 'blue';
      case 'game_reminder':
        return 'orange';
      case 'result':
        return 'green';
      case 'system':
        return 'purple';
      default:
        return 'grey';
    }
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        title,
        message,
        type,
        isRead,
        createdAt,
        metadata,
      ];
}
