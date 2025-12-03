import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/game.dart';
import 'package:basketmanager/core/models/statistics.dart';
import 'package:basketmanager/core/models/judge.dart';
import 'package:basketmanager/core/models/player.dart';
import 'package:basketmanager/core/services/api_service.dart';

@singleton
class GameService {
  final ApiService _apiService;

  GameService(this._apiService);

  // Получить все игры
  Future<List<Game>> getGames({
    int? page,
    int? pageSize,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{};
    if (page != null) queryParams['page'] = page;
    if (pageSize != null) queryParams['page_size'] = pageSize;
    if (search != null && search.isNotEmpty) queryParams['q'] = search;

    final response = await _apiService.get('games/', queryParameters: queryParams);
    
    // Проверяем структуру ответа - может быть массив или объект с results
    List<dynamic> results;
    if (response.data is List) {
      results = response.data as List;
    } else if (response.data is Map && response.data['results'] != null) {
      results = response.data['results'] as List;
    } else {
      results = [];
    }
    
    return results.map((json) => Game.fromJson(json)).toList();
  }

  // Получить игру по ID
  Future<Game> getGame(int id) async {
    final response = await _apiService.get('games/$id/');
    return Game.fromJson(response.data);
  }

  // Создать игру
  Future<Game> createGame(Game game) async {
    final response = await _apiService.post('games/', data: game.toJson());
    return Game.fromJson(response.data);
  }

  // Обновить игру
  Future<Game> updateGame(int id, Game game) async {
    final response = await _apiService.put('games/$id/', data: game.toJson());
    return Game.fromJson(response.data);
  }

  // Частично обновить игру
  Future<Game> patchGame(int id, Map<String, dynamic> data) async {
    final response = await _apiService.patch('games/$id/', data: data);
    return Game.fromJson(response.data);
  }

  // Удалить игру
  Future<void> deleteGame(int id) async {
    await _apiService.delete('games/$id/');
  }

  // Получить игры команды
  Future<List<Game>> getGamesByTeam(int teamId) async {
    final response = await _apiService.get('games/by_team/', queryParameters: {'team_id': teamId});
    final results = response.data['results'] as List;
    return results.map((json) => Game.fromJson(json)).toList();
  }

  // Получить предстоящие игры
  Future<List<Game>> getUpcomingGames() async {
    final response = await _apiService.get('games/upcoming/');
    final results = response.data['results'] as List;
    return results.map((json) => Game.fromJson(json)).toList();
  }

  // Получить статистику игры (с информацией об игроках и командах)
  Future<List<Statistics>> getGameStatistics(int gameId) async {
    try {
      final response = await _apiService.get('games/$gameId/statistics/');
      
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
      print('⚠️ Ошибка загрузки статистики игры: $e');
      return [];
    }
  }

  // Получить судей игры
  Future<List<Judge>> getGameJudges(int gameId) async {
    final response = await _apiService.get('games/$gameId/judges/');
    final results = response.data['results'] as List;
    return results.map((json) => Judge.fromJson(json)).toList();
  }

  // Получить игру с полной информацией (судьи и статистика)
  Future<Map<String, dynamic>> getGameWithDetails(int gameId) async {
    final response = await _apiService.get('games/$gameId/');
    return response.data;
  }

  // Получить счет игры из статистики игроков
  Future<Map<String, int>?> getScoreFromStatistics(int gameId) async {
    try {
      final statistics = await getGameStatistics(gameId);
      
      if (statistics.isEmpty) {
        return null;
      }
      
      // Группируем статистику по командам через player_id
      // Нужно будет получить информацию о команде каждого игрока
      // Пока просто суммируем очки для всех игроков
      int totalPoints = 0;
      for (var stat in statistics) {
        totalPoints += stat.statisticsPoints;
      }
      
      return {
        'total': totalPoints,
      };
    } catch (e) {
      print('⚠️ Ошибка получения счета из статистики: $e');
      return null;
    }
  }

  // Простой расчет счета из статистики по game_id
  Future<GameScore?> calculateGameScore(Game game) async {
    try {
      // Прямой запрос к API статистики по игре
      final response = await _apiService.get('statistics/by_game/', 
        queryParameters: {'game_id': game.id}
      );
      
      List<Statistics> statistics = [];
      if (response.data is List) {
        statistics = (response.data as List).map((json) => Statistics.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        final results = response.data['results'] as List;
        statistics = results.map((json) => Statistics.fromJson(json)).toList();
      }
      
      if (statistics.isEmpty) {
        return null;
      }
      
      int homeTeamScore = 0;
      int awayTeamScore = 0;
      
      // Получаем информацию о игроках для определения их команд
      Map<int, int> playerTeamMap = {}; // player_id -> team_id
      
      for (var stat in statistics) {
        // Если еще не знаем, к какой команде относится игрок
        if (!playerTeamMap.containsKey(stat.playerId)) {
          try {
            // Запрашиваем информацию о игроке
            final playerResponse = await _apiService.get('players/${stat.playerId}/');
            final player = Player.fromJson(playerResponse.data);
            playerTeamMap[stat.playerId] = player.teamId;
          } catch (e) {
            print('⚠️ Не удалось получить информацию об игроке ${stat.playerId}: $e');
            continue;
          }
        }
        
        // Определяем, к какой команде относится игрок
        final playerTeamId = playerTeamMap[stat.playerId];
        
        if (playerTeamId == game.homeTeamId) {
          homeTeamScore += stat.statisticsPoints;
        } else if (playerTeamId == game.awayTeamId) {
          awayTeamScore += stat.statisticsPoints;
        }
      }
      
      return GameScore(
        homeScore: homeTeamScore,
        awayScore: awayTeamScore,
        totalHomeScore: homeTeamScore,
        totalAwayScore: awayTeamScore,
      );
    } catch (e) {
      print('⚠️ Ошибка расчета счета игры: $e');
      return null;
    }
  }
}

// Класс для хранения счета игры
class GameScore {
  final int homeScore;
  final int awayScore;
  final int totalHomeScore;
  final int totalAwayScore;

  GameScore({
    required this.homeScore,
    required this.awayScore,
    required this.totalHomeScore,
    required this.totalAwayScore,
  });

  bool get isComplete => totalHomeScore > 0 || totalAwayScore > 0;
  
  String get scoreDisplay => '$homeScore:$awayScore';
}
