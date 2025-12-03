import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/judging.dart';
import 'package:basketmanager/core/models/judge.dart';
import 'package:basketmanager/core/services/api_service.dart';

@singleton
class JudgingService {
  final ApiService _apiService;

  JudgingService(this._apiService);

  // Получить все назначения судей
  Future<List<Judging>> getJudgings({
    int? page,
    int? pageSize,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (page != null) queryParams['page'] = page;
      if (pageSize != null) queryParams['page_size'] = pageSize;

      final response = await _apiService.get('judging/', queryParameters: queryParams);
      
      // Проверяем структуру ответа
      if (response.data is List) {
        return (response.data as List).map((json) => Judging.fromJson(json)).toList();
      } else if (response.data is Map && response.data['results'] != null) {
        final results = response.data['results'] as List;
        return results.map((json) => Judging.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      // Если API вернул ошибку, возвращаем пустой список
      print('Ошибка получения назначений судей: $e');
      return [];
    }
  }

  // Получить назначение по ID
  Future<Judging> getJudging(int id) async {
    final response = await _apiService.get('judging/$id/');
    return Judging.fromJson(response.data);
  }

  /// Назначить судью на игру через stored procedure (РЕКОМЕНДУЕТСЯ)
  /// 
  /// Этот метод использует хранимую процедуру PostgreSQL для назначения судьи
  /// с автоматическими проверками:
  /// - Существование игры
  /// - Существование судьи
  /// - Отсутствие дубликатов
  /// 
  /// Возвращает созданное назначение или выбрасывает исключение с описанием ошибки
  Future<Judging> assignJudgeToGame({
    required int gameId,
    required int judgeId,
  }) async {
    try {
      final response = await _apiService.post(
        'judging/assign_judge/',
        data: {
          'game_id': gameId,
          'judge_id': judgeId,
        },
      );

      // API возвращает структуру: { "message": "...", "data": { ... } }
      if (response.data is Map && response.data['data'] != null) {
        return Judging.fromJson(response.data['data']);
      } else {
        return Judging.fromJson(response.data);
      }
    } catch (e) {
      // Прокидываем ошибку дальше для обработки в UI
      rethrow;
    }
  }

  /// Создать назначение судьи (обычный метод POST, без stored procedure)
  /// 
  /// ⚠️ Рекомендуется использовать assignJudgeToGame() вместо этого метода
  Future<Judging> createJudging(Judging judging) async {
    final response = await _apiService.post('judging/', data: judging.toJson());
    return Judging.fromJson(response.data);
  }

  // Обновить назначение судьи
  Future<Judging> updateJudging(int id, Judging judging) async {
    final response = await _apiService.put('judging/$id/', data: judging.toJson());
    return Judging.fromJson(response.data);
  }

  // Частично обновить назначение судьи
  Future<Judging> patchJudging(int id, Map<String, dynamic> data) async {
    final response = await _apiService.patch('judging/$id/', data: data);
    return Judging.fromJson(response.data);
  }

  // Удалить назначение судьи
  Future<void> deleteJudging(int id) async {
    await _apiService.delete('judging/$id/');
  }

  // Получить назначения судьи (все игры судьи)
  Future<List<Judging>> getJudgingsByJudge(int judgeId) async {
    final response = await _apiService.get(
      'judging/by_judge/',
      queryParameters: {'judge_id': judgeId},
    );

    if (response.data is List) {
      return (response.data as List).map((json) => Judging.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Judging.fromJson(json)).toList();
    } else {
      return [];
    }
  }

  // Получить назначения на игру (все судьи игры)
  Future<List<Judging>> getJudgingsByGame(int gameId) async {
    final response = await _apiService.get(
      'judging/by_game/',
      queryParameters: {'game_id': gameId},
    );

    if (response.data is List) {
      return (response.data as List).map((json) => Judging.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Judging.fromJson(json)).toList();
    } else {
      return [];
    }
  }

  /// Удалить назначение судьи с игры
  /// Использует endpoint DELETE /api/judging/remove_judge/
  Future<Map<String, dynamic>> removeJudgeFromGame({
    required int gameId,
    required int judgeId,
  }) async {
    try {
      final response = await _apiService.delete(
        'judging/remove_judge/',
        data: {
          'game_id': gameId,
          'judge_id': judgeId,
        },
      );

      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  /// Получить доступных судей для игры
  /// Возвращает список судей, которые еще не назначены на указанную игру
  Future<List<Judge>> getAvailableJudgesForGame(int gameId) async {
    final response = await _apiService.get(
      'judging/available_judges/',
      queryParameters: {'game_id': gameId},
    );

    if (response.data is List) {
      return (response.data as List).map((json) => Judge.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Judge.fromJson(json)).toList();
    } else {
      return [];
    }
  }

  /// Получить статистику судейства
  /// Возвращает статистику по количеству игр каждого судьи
  Future<List<Map<String, dynamic>>> getJudgingStatistics({int? judgeId}) async {
    String endpoint = 'judging/statistics/';
    Map<String, dynamic> queryParams = {};
    
    if (judgeId != null) {
      queryParams['judge_id'] = judgeId;
    }

    final response = await _apiService.get(endpoint, queryParameters: queryParams);

    if (response.data is List) {
      return (response.data as List).cast<Map<String, dynamic>>();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.cast<Map<String, dynamic>>();
    } else {
      return [];
    }
  }

  /// Получить судей для игры (альтернативный endpoint)
  /// Использует endpoint GET /api/games/{game_id}/judges/
  Future<List<Map<String, dynamic>>> getGameJudges(int gameId) async {
    final response = await _apiService.get('games/$gameId/judges/');

    if (response.data is List) {
      return (response.data as List).cast<Map<String, dynamic>>();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.cast<Map<String, dynamic>>();
    } else {
      return [];
    }
  }
}

