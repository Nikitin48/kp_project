import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/application.dart';
import 'package:basketmanager/core/services/api_service.dart';
import 'package:basketmanager/core/services/notification_service.dart';
import 'package:basketmanager/core/services/competition_service.dart';
import 'package:basketmanager/core/services/coach_service.dart';

@singleton
class ApplicationService {
  final ApiService _apiService;
  final NotificationService _notificationService;
  final CompetitionService _competitionService;
  final CoachService _coachService;

  ApplicationService(
    this._apiService,
    this._notificationService,
    this._competitionService,
    this._coachService,
  );

  // Получить все заявки
  Future<List<Application>> getApplications({
    int? page,
    int? pageSize,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{};
    if (page != null) queryParams['page'] = page;
    if (pageSize != null) queryParams['page_size'] = pageSize;
    if (search != null && search.isNotEmpty) queryParams['q'] = search;

    final response = await _apiService.get('applications/', queryParameters: queryParams);
    
    // Проверяем структуру ответа
    if (response.data is List) {
      return (response.data as List).map((json) => Application.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Application.fromJson(json)).toList();
    } else {
      return [];
    }
  }

  // Получить заявку по ID
  Future<Application> getApplication(int id) async {
    final response = await _apiService.get('applications/$id/');
    return Application.fromJson(response.data);
  }

  // Создать заявку
  Future<Application> createApplication(Application application) async {
    final response = await _apiService.post('applications/', data: application.toJson());
    return Application.fromJson(response.data);
  }

  // Обновить заявку
  Future<Application> updateApplication(int id, Application application) async {
    final response = await _apiService.put('applications/$id/', data: application.toJson());
    return Application.fromJson(response.data);
  }

  // Частично обновить заявку
  Future<Application> patchApplication(int id, Map<String, dynamic> data) async {
    final response = await _apiService.patch('applications/$id/', data: data);
    return Application.fromJson(response.data);
  }

  // Удалить заявку
  Future<void> deleteApplication(int id) async {
    await _apiService.delete('applications/$id/');
  }

  // Получить заявки на соревнование
  Future<List<Application>> getApplicationsByCompetition(int competitionId) async {
    final response = await _apiService.get(
      'applications/by_competition/',
      queryParameters: {'competition_id': competitionId},
    );
    
    if (response.data is List) {
      return (response.data as List).map((json) => Application.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Application.fromJson(json)).toList();
    } else {
      return [];
    }
  }

  // Получить заявки тренера
  Future<List<Application>> getApplicationsByCoach(int coachId) async {
    final response = await _apiService.get(
      'applications/by_coach/',
      queryParameters: {'coach_id': coachId},
    );
    
    if (response.data is List) {
      return (response.data as List).map((json) => Application.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Application.fromJson(json)).toList();
    } else {
      return [];
    }
  }

  // Получить заявки по статусу
  Future<List<Application>> getApplicationsByStatus(String status) async {
    final response = await _apiService.get(
      'applications/by_status/',
      queryParameters: {'status': status},
    );
    
    if (response.data is List) {
      return (response.data as List).map((json) => Application.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Application.fromJson(json)).toList();
    } else {
      return [];
    }
  }

  // Одобрить заявку
  Future<Application> approveApplication(int id) async {
    debugPrint('📝 Одобрение заявки $id');
    final response = await _apiService.post('applications/$id/approve/');
    final application = Application.fromJson(response.data);
    
    // Создаем уведомление для тренера
    await _createApplicationStatusNotification(application, 'approved');
    
    debugPrint('✅ Заявка $id одобрена');
    return application;
  }

  // Отклонить заявку
  Future<Application> rejectApplication(int id) async {
    debugPrint('📝 Отклонение заявки $id');
    final response = await _apiService.post('applications/$id/reject/');
    final application = Application.fromJson(response.data);
    
    // Создаем уведомление для тренера
    await _createApplicationStatusNotification(application, 'rejected');
    
    debugPrint('✅ Заявка $id отклонена');
    return application;
  }

  // Создать уведомление о статусе заявки
  Future<void> _createApplicationStatusNotification(Application application, String status) async {
    try {
      // Получаем данные о соревновании и тренере
      final competition = await _competitionService.getCompetition(application.competitionId);
      final coach = await _coachService.getCoach(application.coachId);
      
      // Если у тренера есть привязанный пользователь, создаем уведомление
      if (coach.userId != null) {
        await _notificationService.createApplicationStatusNotification(
          userId: coach.userId!,
          status: status,
          competitionName: competition.competitionName,
          applicationId: application.id,
        );
        debugPrint('🔔 Создано уведомление для тренера ${coach.coachFullName}');
      } else {
        debugPrint('⚠️ У тренера ${coach.coachFullName} нет привязанного пользователя');
      }
    } catch (e) {
      debugPrint('❌ Ошибка создания уведомления о статусе заявки: $e');
      // Не прерываем основной процесс, если уведомление не удалось создать
    }
  }
}
