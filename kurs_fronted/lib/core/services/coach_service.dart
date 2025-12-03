import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/coach.dart';
import 'package:basketmanager/core/services/api_service.dart';

@singleton
class CoachService {
  final ApiService _apiService;

  CoachService(this._apiService);

  // Получить всех тренеров
  Future<List<Coach>> getCoaches({
    int? page,
    int? pageSize,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{};
    if (page != null) queryParams['page'] = page;
    if (pageSize != null) queryParams['page_size'] = pageSize;
    if (search != null && search.isNotEmpty) queryParams['q'] = search;

    final response = await _apiService.get('coaches/', queryParameters: queryParams);
    
    // Проверяем структуру ответа
    if (response.data is List) {
      return (response.data as List).map((json) => Coach.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Coach.fromJson(json)).toList();
    } else {
      return [];
    }
  }

  // Получить тренера по ID
  Future<Coach> getCoach(int id) async {
    debugPrint('');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('📥 GET ЗАПРОС: Получение тренера (ID: $id)');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('   Endpoint: GET coaches/$id/');
    debugPrint('   🌐 Отправка запроса на сервер...');
    
    try {
      final response = await _apiService.get('coaches/$id/');
      
      debugPrint('   ✅ Получен ответ от сервера');
      debugPrint('   📥 Статус ответа: ${response.statusCode}');
      debugPrint('   📦 Полный ответ (raw): ${response.data}');
      
      debugPrint('');
      debugPrint('   🔍 Детальная информация из ответа:');
      if (response.data is Map) {
        final responseData = response.data as Map<String, dynamic>;
        responseData.forEach((key, value) {
          debugPrint('      "$key": ${value is String ? '"$value"' : value} (${value.runtimeType})');
        });
      }
      
      debugPrint('');
      debugPrint('   🔄 Парсинг ответа в модель Coach...');
      final coach = Coach.fromJson(response.data);
      
      debugPrint('   ✅ Парсинг выполнен успешно');
      debugPrint('');
      debugPrint('   📊 Данные тренера:');
      debugPrint('      - ID: ${coach.id}');
      debugPrint('      - userId: ${coach.userId ?? "не привязан"}');
      debugPrint('      - teamId: ${coach.teamId}');
      debugPrint('      - ФИО: ${coach.coachFullName}');
      debugPrint('      - Возраст: ${coach.coachAge}');
      debugPrint('      - Пол: ${coach.coachGender}');
      debugPrint('      - Телефон: ${coach.coachNumberPhone ?? "не указан"}');
      
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('');
      
      return coach;
    } catch (e, stackTrace) {
      debugPrint('');
      debugPrint('   ❌ ОШИБКА при GET запросе:');
      debugPrint('      Ошибка: $e');
      debugPrint('      Тип: ${e.runtimeType}');
      debugPrint('      Stack trace:');
      debugPrint('      $stackTrace');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('');
      rethrow;
    }
  }

  // Создать тренера
  Future<Coach> createCoach(Coach coach) async {
    final response = await _apiService.post('coaches/', data: coach.toJson());
    return Coach.fromJson(response.data);
  }

  // Обновить тренера
  Future<Coach> updateCoach(int id, Coach coach) async {
    debugPrint('');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('📤 PUT ЗАПРОС: Обновление тренера (ID: $id)');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('   Endpoint: PUT coaches/$id/');
    debugPrint('   Тренер ID: $id');
    
    final data = coach.toJson();
    debugPrint('');
    debugPrint('   📦 Данные для отправки (JSON):');
    data.forEach((key, value) {
      debugPrint('      "$key": ${value is String ? '"$value"' : value} (${value.runtimeType})');
    });
    
    debugPrint('');
    debugPrint('   🔍 Детальная информация о данных:');
    debugPrint('      - coach_id: ${data['coach_id'] ?? "отсутствует"}');
    debugPrint('      - user_id: ${data['user_id'] ?? "null (будет отвязан)"}');
    debugPrint('      - team: ${data['team'] ?? "отсутствует"}');
    debugPrint('      - coach_full_name: ${data['coach_full_name'] ?? "отсутствует"}');
    debugPrint('      - coach_age: ${data['coach_age'] ?? "отсутствует"}');
    debugPrint('      - coach_gender: ${data['coach_gender'] ?? "отсутствует"}');
    debugPrint('      - coach_number_phone: ${data['coach_number_phone'] ?? "null (не указан)"}');
    
    debugPrint('');
    debugPrint('   🌐 Отправка запроса на сервер...');
    try {
      final response = await _apiService.put('coaches/$id/', data: data);
      
      debugPrint('   ✅ Получен ответ от сервера');
      debugPrint('   📥 Статус ответа: ${response.statusCode}');
      debugPrint('   📦 Полный ответ (raw): ${response.data}');
      
      debugPrint('');
      debugPrint('   🔍 Детальная информация из ответа:');
      if (response.data is Map) {
        final responseData = response.data as Map<String, dynamic>;
        responseData.forEach((key, value) {
          debugPrint('      "$key": ${value is String ? '"$value"' : value} (${value.runtimeType})');
        });
      }
      
      debugPrint('');
      debugPrint('   🔄 Парсинг ответа в модель Coach...');
      final updatedCoach = Coach.fromJson(response.data);
      
      debugPrint('   ✅ Парсинг выполнен успешно');
      debugPrint('');
      debugPrint('   📊 Результат обновления:');
      debugPrint('      - ID тренера: ${updatedCoach.id}');
      debugPrint('      - userId: ${updatedCoach.userId ?? "не привязан"}');
      debugPrint('      - teamId: ${updatedCoach.teamId}');
      debugPrint('      - ФИО: ${updatedCoach.coachFullName}');
      debugPrint('      - Возраст: ${updatedCoach.coachAge}');
      debugPrint('      - Пол: ${updatedCoach.coachGender}');
      debugPrint('      - Телефон: ${updatedCoach.coachNumberPhone ?? "не указан"}');
      
      // Проверка совпадения userId
      if (data['user_id'] != null) {
        final expectedUserId = data['user_id'] as int?;
        final actualUserId = updatedCoach.userId;
        if (expectedUserId != actualUserId) {
          debugPrint('');
          debugPrint('   ⚠️ ВНИМАНИЕ: userId не совпадает!');
          debugPrint('      Ожидалось: $expectedUserId');
          debugPrint('      Получено: $actualUserId');
        } else {
          debugPrint('');
          debugPrint('   ✅ userId совпадает с ожидаемым: $actualUserId');
        }
      }
      
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('');
      
      return updatedCoach;
    } catch (e, stackTrace) {
      debugPrint('');
      debugPrint('   ❌ ОШИБКА при PUT запросе:');
      debugPrint('      Ошибка: $e');
      debugPrint('      Тип: ${e.runtimeType}');
      debugPrint('      Stack trace:');
      debugPrint('      $stackTrace');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('');
      rethrow;
    }
  }

  // Частично обновить тренера
  Future<Coach> patchCoach(int id, Map<String, dynamic> data) async {
    debugPrint('');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('📤 PATCH ЗАПРОС: Частичное обновление тренера (ID: $id)');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('   Endpoint: PATCH coaches/$id/');
    debugPrint('   Тренер ID: $id');
    debugPrint('');
    debugPrint('   ⚠️ ВНИМАНИЕ: Сервер требует все обязательные поля даже при PATCH');
    debugPrint('   Убедитесь, что отправляются все необходимые поля!');
    
    debugPrint('');
    debugPrint('   📦 Данные для отправки (JSON):');
    data.forEach((key, value) {
      debugPrint('      "$key": ${value is String ? '"$value"' : value} (${value.runtimeType})');
    });
    
    debugPrint('');
    debugPrint('   🔍 Детальная информация о данных:');
    if (data.containsKey('user_id') || data.containsKey('user')) {
      final userId = data['user_id'] ?? data['user'];
      debugPrint('      - user/user_id: ${userId ?? "null (будет отвязан)"}');
      if (userId != null) {
        debugPrint('         → Действие: ${userId is int ? "Привязать к пользователю ID=$userId" : "Отвязать пользователя"}');
      } else {
        debugPrint('         → Действие: Отвязать пользователя');
      }
    }
    
    // Проверяем наличие обязательных полей
    final requiredFields = ['coach_full_name', 'coach_age', 'coach_gender', 'team'];
    final missingFields = requiredFields.where((field) => !data.containsKey(field)).toList();
    if (missingFields.isNotEmpty) {
      debugPrint('');
      debugPrint('   ⚠️ ВНИМАНИЕ: Отсутствуют обязательные поля: ${missingFields.join(", ")}');
      debugPrint('   Сервер может вернуть ошибку 400!');
    }
    
    debugPrint('');
    debugPrint('   🌐 Отправка PATCH запроса на сервер...');
    try {
      final response = await _apiService.patch('coaches/$id/', data: data);
      
      debugPrint('   ✅ Получен ответ от сервера');
      debugPrint('   📥 Статус ответа: ${response.statusCode}');
      debugPrint('   📦 Полный ответ (raw): ${response.data}');
      
      debugPrint('');
      debugPrint('   🔍 Детальная информация из ответа:');
      if (response.data is Map) {
        final responseData = response.data as Map<String, dynamic>;
        responseData.forEach((key, value) {
          debugPrint('      "$key": ${value is String ? '"$value"' : value} (${value.runtimeType})');
        });
      }
      
      debugPrint('');
      debugPrint('   🔄 Парсинг ответа в модель Coach...');
      final updatedCoach = Coach.fromJson(response.data);
      
      debugPrint('   ✅ Парсинг выполнен успешно');
      debugPrint('');
      debugPrint('   📊 Результат частичного обновления:');
      debugPrint('      - ID тренера: ${updatedCoach.id}');
      debugPrint('      - userId: ${updatedCoach.userId ?? "не привязан"}');
      
      // Проверка совпадения userId
      final expectedUserId = data['user_id'] ?? data['user'];
      if (expectedUserId != null) {
        final actualUserId = updatedCoach.userId;
        debugPrint('');
        debugPrint('   🔍 Проверка userId:');
        debugPrint('      Отправлено (user_id/user): ${expectedUserId is int ? expectedUserId : "null"}');
        debugPrint('      Получено: ${actualUserId ?? "null"}');
        if (expectedUserId != actualUserId) {
          debugPrint('      ⚠️ НЕ СОВПАДАЕТ!');
          debugPrint('      Возможные причины:');
          debugPrint('         - Сервер не сохранил user_id');
          debugPrint('         - Проблема с правами доступа');
          debugPrint('         - Поле называется по-другому на сервере');
        } else {
          debugPrint('      ✅ Совпадает!');
        }
      }
      
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('');
      
      return updatedCoach;
    } catch (e, stackTrace) {
      debugPrint('');
      debugPrint('   ❌ ОШИБКА при PATCH запросе:');
      debugPrint('      Ошибка: $e');
      debugPrint('      Тип: ${e.runtimeType}');
      
      // Если это DioException, пытаемся извлечь детали ответа
      if (e.toString().contains('DioException')) {
        debugPrint('      ⚠️ Возможные причины:');
        debugPrint('         - Сервер требует все обязательные поля');
        debugPrint('         - Неверный формат данных');
        debugPrint('         - Проблема с правами доступа');
      }
      
      debugPrint('      Stack trace:');
      debugPrint('      $stackTrace');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('');
      rethrow;
    }
  }

  // Удалить тренера
  Future<void> deleteCoach(int id) async {
    if (id <= 0) {
      throw Exception('Нельзя удалить тренера с невалидным ID: $id');
    }
    await _apiService.delete('coaches/$id/');
  }

  // Поиск тренеров по имени
  Future<List<Coach>> searchCoaches(String query) async {
    final response = await _apiService.get('coaches/search/', queryParameters: {'q': query});
    
    if (response.data is List) {
      return (response.data as List).map((json) => Coach.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Coach.fromJson(json)).toList();
    } else {
      return [];
    }
  }

  // Получить тренеров команды
  Future<List<Coach>> getCoachesByTeam(int teamId) async {
    final response = await _apiService.get('teams/$teamId/coaches/');
    
    if (response.data is List) {
      return (response.data as List).map((json) => Coach.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Coach.fromJson(json)).toList();
    } else {
      return [];
    }
  }

  // Получить отфильтрованных тренеров
  Future<List<Coach>> getFilteredCoaches({
    int? teamId,
    String? sortBy,
    String? order,
  }) async {
    final queryParams = <String, dynamic>{};
    if (teamId != null) queryParams['team_id'] = teamId;
    if (sortBy != null) queryParams['sort_by'] = sortBy;
    if (order != null) queryParams['order'] = order;

    final response = await _apiService.get('coaches/filtered/', queryParameters: queryParams);
    
    // Проверяем структуру ответа
    if (response.data is List) {
      return (response.data as List).map((json) => Coach.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Coach.fromJson(json)).toList();
    } else {
      return [];
    }
  }

}

