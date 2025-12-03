import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/statistics.dart';
import 'package:basketmanager/core/services/api_service.dart';

@singleton
class StatisticsService {
  final ApiService _apiService;

  StatisticsService(this._apiService);

  // Получить всю статистику
  Future<List<Statistics>> getStatistics({
    int? page,
    int? pageSize,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (page != null) queryParams['page'] = page;
      if (pageSize != null) queryParams['page_size'] = pageSize;

      final response = await _apiService.get('statistics/', queryParameters: queryParams);
      
      // Проверяем формат ответа
      if (response.data is List) {
        return (response.data as List).map((json) => Statistics.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        final results = response.data['results'] as List;
        return results.map((json) => Statistics.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Ошибка загрузки статистики: $e');
      // Возвращаем пустой список вместо выброса ошибки
      return [];
    }
  }

  // Получить конкретную запись статистики
  Future<Statistics?> getStatisticsById(int id) async {
    try {
    final response = await _apiService.get('statistics/$id/');
    return Statistics.fromJson(response.data);
    } catch (e) {
      print('Ошибка загрузки статистики по ID: $e');
      return null;
    }
  }

  // Получить статистику игрока
  Future<List<Statistics>> getStatisticsByPlayer(int playerId) async {
    try {
      final response = await _apiService.get(
        'statistics/by_player/',
        queryParameters: {'player_id': playerId},
      );
      
      if (response.data is List) {
        return (response.data as List).map((json) => Statistics.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        final results = response.data['results'] as List;
        return results.map((json) => Statistics.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('⚠️ Ошибка загрузки статистики игрока $playerId: $e');
      // Возвращаем пустой список - статистика может отсутствовать
      return [];
    }
  }

  // Получить статистику игры
  Future<List<Statistics>> getStatisticsByGame(int gameId) async {
    try {
      final response = await _apiService.get(
        'statistics/by_game/',
        queryParameters: {'game_id': gameId},
      );
      
      if (response.data is List) {
        return (response.data as List).map((json) => Statistics.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
    final results = response.data['results'] as List;
    return results.map((json) => Statistics.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Ошибка загрузки статистики игры: $e');
      return [];
    }
  }

  // Получить топ бомбардиров
  Future<List<Statistics>> getTopScorers({int limit = 10}) async {
    try {
      final response = await _apiService.get(
        'statistics/top_scorers/',
        queryParameters: {'limit': limit},
      );
      
      if (response.data is List) {
        return (response.data as List).map((json) => Statistics.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        final results = response.data['results'] as List;
        return results.map((json) => Statistics.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('⚠️ Ошибка загрузки топ бомбардиров: $e');
      // Эндпоинт может быть не настроен на сервере
      return [];
    }
  }

  // Получить топ игроков по подборам
  Future<List<Statistics>> getTopRebounders({int limit = 10}) async {
    try {
      final response = await _apiService.get(
        'statistics/top_rebounders/',
        queryParameters: {'limit': limit},
      );
      
      if (response.data is List) {
        return (response.data as List).map((json) => Statistics.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        final results = response.data['results'] as List;
        return results.map((json) => Statistics.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('⚠️ Ошибка загрузки топ игроков по подборам: $e');
      return [];
    }
  }

  // Получить топ игроков по передачам
  Future<List<Statistics>> getTopAssisters({int limit = 10}) async {
    try {
      final response = await _apiService.get(
        'statistics/top_assisters/',
        queryParameters: {'limit': limit},
      );
      
      if (response.data is List) {
        return (response.data as List).map((json) => Statistics.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        final results = response.data['results'] as List;
        return results.map((json) => Statistics.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('⚠️ Ошибка загрузки топ игроков по передачам: $e');
      return [];
    }
  }

  // Получить топ игроков по перехватам
  Future<List<Statistics>> getTopStealers({int limit = 10}) async {
    try {
      final response = await _apiService.get(
        'statistics/top_stealers/',
        queryParameters: {'limit': limit},
      );
      
      if (response.data is List) {
        return (response.data as List).map((json) => Statistics.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        final results = response.data['results'] as List;
        return results.map((json) => Statistics.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('⚠️ Ошибка загрузки топ игроков по перехватам: $e');
      return [];
    }
  }

  // Создать запись статистики
  Future<Statistics?> createStatistics(Statistics statistics) async {
    try {
      final response = await _apiService.post(
        'statistics/',
        data: statistics.toJson(),
      );
      return Statistics.fromJson(response.data);
    } catch (e) {
      print('Ошибка создания статистики: $e');
      rethrow;
    }
  }

  // Обновить статистику (полностью)
  Future<Statistics?> updateStatistics(int id, Statistics statistics) async {
    try {
      final response = await _apiService.put(
        'statistics/$id/',
        data: statistics.toJson(),
      );
      return Statistics.fromJson(response.data);
    } catch (e) {
      print('Ошибка обновления статистики: $e');
      rethrow;
    }
  }

  // Частично обновить статистику
  Future<Statistics?> patchStatistics(int id, Map<String, dynamic> data) async {
    try {
      final response = await _apiService.patch(
        'statistics/$id/',
        data: data,
      );
      return Statistics.fromJson(response.data);
    } catch (e) {
      print('Ошибка частичного обновления статистики: $e');
      rethrow;
    }
  }

  // Удалить статистику
  Future<void> deleteStatistics(int id) async {
    try {
      await _apiService.delete('statistics/$id/');
    } catch (e) {
      print('Ошибка удаления статистики: $e');
      rethrow;
    }
  }

  // Вспомогательные методы

  // Получить средние показатели игрока
  Future<Map<String, dynamic>?> getPlayerAverages(int playerId) async {
    try {
      final stats = await getStatisticsByPlayer(playerId);
      
      if (stats.isEmpty) return null;
      
      final gamesPlayed = stats.length;
      final totals = stats.fold<Map<String, int>>(
        {
          'points': 0,
          'rebounds': 0,
          'assists': 0,
          'blocks': 0,
          'steals': 0,
          'fouls': 0,
        },
        (acc, s) => {
          'points': acc['points']! + s.statisticsPoints,
          'rebounds': acc['rebounds']! + s.statisticsRebounds,
          'assists': acc['assists']! + s.statisticsAssists,
          'blocks': acc['blocks']! + s.statisticsBlocks,
          'steals': acc['steals']! + s.statisticsSteals,
          'fouls': acc['fouls']! + s.statisticsFouls,
        },
      );
      
      return {
        'gamesPlayed': gamesPlayed,
        'avgPoints': (totals['points']! / gamesPlayed).toStringAsFixed(1),
        'avgRebounds': (totals['rebounds']! / gamesPlayed).toStringAsFixed(1),
        'avgAssists': (totals['assists']! / gamesPlayed).toStringAsFixed(1),
        'avgBlocks': (totals['blocks']! / gamesPlayed).toStringAsFixed(1),
        'avgSteals': (totals['steals']! / gamesPlayed).toStringAsFixed(1),
        'avgFouls': (totals['fouls']! / gamesPlayed).toStringAsFixed(1),
        'totalPoints': totals['points'],
        'totalRebounds': totals['rebounds'],
        'totalAssists': totals['assists'],
        'totalBlocks': totals['blocks'],
        'totalSteals': totals['steals'],
        'totalFouls': totals['fouls'],
      };
    } catch (e) {
      print('Ошибка вычисления средних показателей: $e');
      return null;
    }
  }

  // Получить сводку игры
  Future<Map<String, dynamic>?> getGameSummary(int gameId) async {
    try {
      final stats = await getStatisticsByGame(gameId);
      
      if (stats.isEmpty) return null;
      
      final totalPoints = stats.fold<int>(0, (sum, s) => sum + s.statisticsPoints);
      final totalRebounds = stats.fold<int>(0, (sum, s) => sum + s.statisticsRebounds);
      final totalAssists = stats.fold<int>(0, (sum, s) => sum + s.statisticsAssists);
      
      final highestScorer = stats.reduce(
        (max, s) => s.statisticsPoints > max.statisticsPoints ? s : max,
      );
      
      return {
        'totalPlayers': stats.length,
        'totalPoints': totalPoints,
        'totalRebounds': totalRebounds,
        'totalAssists': totalAssists,
        'highestScorer': {
          'playerId': highestScorer.playerId,
          'playerName': highestScorer.playerName,
          'points': highestScorer.statisticsPoints,
        },
      };
    } catch (e) {
      print('Ошибка получения сводки игры: $e');
      return null;
    }
  }

  // Создать или обновить статистику игрока в игре
  Future<Statistics?> createOrUpdateStatistics({
    required int playerId,
    required int gameId,
    required Map<String, dynamic> stats,
  }) async {
    try {
      // Проверяем, существует ли уже запись
      final existing = await getStatisticsByPlayer(playerId);
      final existingRecord = existing.where((s) => s.gameId == gameId).firstOrNull;
      
      final data = {
        'player': playerId,
        'game': gameId,
        'statistics_points': stats['points'] ?? 0,
        'statistics_rebounds': stats['rebounds'] ?? 0,
        'statistics_assists': stats['assists'] ?? 0,
        'statistics_blocks': stats['blocks'] ?? 0,
        'statistics_steals': stats['steals'] ?? 0,
        'statistics_fouls': stats['fouls'] ?? 0,
      };
      
      if (existingRecord != null && existingRecord.id != null) {
        // Обновляем существующую запись
        return await patchStatistics(existingRecord.id!, data);
      } else {
        // Создаём новую запись
        final newStats = Statistics(
          playerId: playerId,
          gameId: gameId,
          statisticsPoints: data['statistics_points'],
          statisticsRebounds: data['statistics_rebounds'],
          statisticsAssists: data['statistics_assists'],
          statisticsBlocks: data['statistics_blocks'],
          statisticsSteals: data['statistics_steals'],
          statisticsFouls: data['statistics_fouls'],
        );
        return await createStatistics(newStats);
      }
    } catch (e) {
      print('Ошибка создания/обновления статистики: $e');
      rethrow;
    }
  }
}

// Extension для удобства работы с null-safety
extension _FirstWhereOrNull<E> on Iterable<E> {
  E? get firstOrNull {
    final iterator = this.iterator;
    if (iterator.moveNext()) {
      return iterator.current;
    }
    return null;
  }
}