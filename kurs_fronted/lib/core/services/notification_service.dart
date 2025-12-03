import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/notification.dart';
import 'package:basketmanager/core/services/api_service.dart';

@singleton
class NotificationService {
  final ApiService _apiService;

  NotificationService(this._apiService);

  /// Получить все уведомления пользователя
  Future<List<Notification>> getNotifications() async {
    try {
      debugPrint('🔔 Получение уведомлений пользователя');
      final response = await _apiService.get('/notifications/');
      
      if (response.data is List) {
        final notifications = (response.data as List)
            .map((json) => Notification.fromJson(json))
            .toList();
        debugPrint('✅ Получено уведомлений: ${notifications.length}');
        return notifications;
      } else {
        debugPrint('⚠️ Неожиданный формат ответа для уведомлений');
        return [];
      }
    } catch (e) {
      debugPrint('❌ Ошибка получения уведомлений: $e');
      rethrow;
    }
  }

  /// Получить непрочитанные уведомления
  Future<List<Notification>> getUnreadNotifications() async {
    try {
      debugPrint('🔔 Получение непрочитанных уведомлений');
      final response = await _apiService.get('/notifications/unread/');
      
      if (response.data is List) {
        final notifications = (response.data as List)
            .map((json) => Notification.fromJson(json))
            .toList();
        debugPrint('✅ Получено непрочитанных уведомлений: ${notifications.length}');
        return notifications;
      } else {
        debugPrint('⚠️ Неожиданный формат ответа для непрочитанных уведомлений');
        return [];
      }
    } catch (e) {
      debugPrint('❌ Ошибка получения непрочитанных уведомлений: $e');
      rethrow;
    }
  }

  /// Отметить уведомление как прочитанное
  Future<void> markAsRead(int notificationId) async {
    try {
      debugPrint('🔔 Отметка уведомления $notificationId как прочитанное');
      await _apiService.patch('/notifications/$notificationId/mark_read/');
      debugPrint('✅ Уведомление отмечено как прочитанное');
    } catch (e) {
      debugPrint('❌ Ошибка отметки уведомления как прочитанного: $e');
      rethrow;
    }
  }

  /// Отметить все уведомления как прочитанные
  Future<void> markAllAsRead() async {
    try {
      debugPrint('🔔 Отметка всех уведомлений как прочитанных');
      await _apiService.patch('/notifications/mark_all_read/');
      debugPrint('✅ Все уведомления отмечены как прочитанные');
    } catch (e) {
      debugPrint('❌ Ошибка отметки всех уведомлений как прочитанных: $e');
      rethrow;
    }
  }

  /// Удалить уведомление
  Future<void> deleteNotification(int notificationId) async {
    try {
      debugPrint('🔔 Удаление уведомления $notificationId');
      await _apiService.delete('/notifications/$notificationId/');
      debugPrint('✅ Уведомление удалено');
    } catch (e) {
      debugPrint('❌ Ошибка удаления уведомления: $e');
      rethrow;
    }
  }

  /// Создать уведомление (для администраторов)
  Future<Notification> createNotification({
    required int userId,
    required String title,
    required String message,
    required String type,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      debugPrint('🔔 Создание уведомления для пользователя $userId');
      final data = {
        'user_id': userId,
        'title': title,
        'message': message,
        'type': type,
        if (metadata != null) 'metadata': metadata,
      };
      
      final response = await _apiService.post('/notifications/', data: data);
      final notification = Notification.fromJson(response.data);
      debugPrint('✅ Уведомление создано: ${notification.id}');
      return notification;
    } catch (e) {
      debugPrint('❌ Ошибка создания уведомления: $e');
      rethrow;
    }
  }

  /// Создать уведомление о статусе заявки
  Future<Notification> createApplicationStatusNotification({
    required int userId,
    required String status,
    required String competitionName,
    required int applicationId,
  }) async {
    String title;
    String message;
    
    switch (status) {
      case 'approved':
        title = 'Заявка одобрена';
        message = 'Ваша заявка на участие в соревновании "$competitionName" была одобрена.';
        break;
      case 'rejected':
        title = 'Заявка отклонена';
        message = 'Ваша заявка на участие в соревновании "$competitionName" была отклонена.';
        break;
      default:
        title = 'Статус заявки изменен';
        message = 'Статус вашей заявки на участие в соревновании "$competitionName" был изменен.';
    }

    return createNotification(
      userId: userId,
      title: title,
      message: message,
      type: 'application_status',
      metadata: {
        'application_id': applicationId,
        'competition_name': competitionName,
        'status': status,
      },
    );
  }

  /// Создать уведомление о напоминании об игре
  Future<Notification> createGameReminderNotification({
    required int userId,
    required String homeTeamName,
    required String awayTeamName,
    required DateTime gameDate,
    required int gameId,
  }) async {
    final formattedDate = '${gameDate.day}.${gameDate.month}.${gameDate.year} в ${gameDate.hour}:${gameDate.minute.toString().padLeft(2, '0')}';
    
    return createNotification(
      userId: userId,
      title: 'Напоминание об игре',
      message: 'Завтра в $formattedDate состоится игра $homeTeamName vs $awayTeamName',
      type: 'game_reminder',
      metadata: {
        'game_id': gameId,
        'home_team': homeTeamName,
        'away_team': awayTeamName,
        'game_date': gameDate.toIso8601String(),
      },
    );
  }

  /// Создать уведомление о результате игры
  Future<Notification> createGameResultNotification({
    required int userId,
    required String homeTeamName,
    required String awayTeamName,
    required int homeScore,
    required int awayScore,
    required int gameId,
  }) async {
    return createNotification(
      userId: userId,
      title: 'Результат игры',
      message: '$homeTeamName $homeScore - $awayScore $awayTeamName',
      type: 'result',
      metadata: {
        'game_id': gameId,
        'home_team': homeTeamName,
        'away_team': awayTeamName,
        'home_score': homeScore,
        'away_score': awayScore,
      },
    );
  }
}
