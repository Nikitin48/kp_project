import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/competition.dart';
import 'package:basketmanager/core/models/game.dart';
import 'package:basketmanager/core/models/team.dart';
import 'package:basketmanager/core/models/player.dart';
import 'package:basketmanager/core/models/coach.dart';
import 'package:basketmanager/core/models/judge.dart';
import 'package:basketmanager/core/models/statistics.dart';
import 'package:basketmanager/core/models/stage.dart';
import 'package:basketmanager/core/models/application.dart';
import 'package:basketmanager/core/services/api_service.dart';

@singleton
class CompetitionService {
  final ApiService _apiService;

  CompetitionService(this._apiService);

  // Получить все соревнования
  Future<List<Competition>> getCompetitions({
    int? page,
    int? pageSize,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{};
    if (page != null) queryParams['page'] = page;
    if (pageSize != null) queryParams['page_size'] = pageSize;
    if (search != null && search.isNotEmpty) queryParams['q'] = search;

    final response = await _apiService.get('competitions/', queryParameters: queryParams);
    
    // Проверяем структуру ответа - может быть массив или объект с results
    List<dynamic> results;
    if (response.data is List) {
      results = response.data as List;
    } else if (response.data is Map && response.data['results'] != null) {
      results = response.data['results'] as List;
    } else {
      results = [];
    }
    
    return results.map((json) => Competition.fromJson(json)).toList();
  }

  // Получить соревнование по ID
  Future<Competition> getCompetition(int id) async {
    final response = await _apiService.get('competitions/$id/');
    return Competition.fromJson(response.data);
  }

  // Создать соревнование
  Future<Competition> createCompetition(Competition competition) async {
    final response = await _apiService.post('competitions/', data: competition.toJson());
    return Competition.fromJson(response.data);
  }

  // Обновить соревнование
  Future<Competition> updateCompetition(int id, Competition competition) async {
    final response = await _apiService.put('competitions/$id/', data: competition.toJson());
    return Competition.fromJson(response.data);
  }

  // Частично обновить соревнование
  Future<Competition> patchCompetition(int id, Map<String, dynamic> data) async {
    final response = await _apiService.patch('competitions/$id/', data: data);
    return Competition.fromJson(response.data);
  }

  // Удалить соревнование
  Future<void> deleteCompetition(int id) async {
    await _apiService.delete('competitions/$id/');
  }

  // Получить игры соревнования
  Future<List<Game>> getCompetitionGames(int competitionId) async {
    try {
      final response = await _apiService.get('competitions/$competitionId/games/');
      
      // Проверяем формат ответа - может быть массив или объект с results
      if (response.data is List) {
        // Данные возвращаются напрямую в виде массива
        return (response.data as List).map((json) => Game.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        // Данные в формате пагинации с ключом results
        final results = response.data['results'] as List;
        return results.map((json) => Game.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Ошибка загрузки игр соревнования: $e');
      return [];
    }
  }

  // Получить команды соревнования
  Future<List<Team>> getCompetitionTeams(int competitionId) async {
    try {
      final response = await _apiService.get('competitions/$competitionId/teams/');
      
      if (response.data is List) {
        return (response.data as List).map((json) => Team.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        final results = response.data['results'] as List;
        return results.map((json) => Team.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Ошибка загрузки команд соревнования: $e');
      return [];
    }
  }

  // Получить активные соревнования (текущие)
  Future<List<Competition>> getActiveCompetitions() async {
    final response = await _apiService.get('competitions/active/');
    final results = response.data['results'] as List;
    return results.map((json) => Competition.fromJson(json)).toList();
  }

  // Получить предстоящие соревнования
  Future<List<Competition>> getUpcomingCompetitions() async {
    final response = await _apiService.get('competitions/upcoming/');
    final results = response.data['results'] as List;
    return results.map((json) => Competition.fromJson(json)).toList();
  }

  // Получить завершенные соревнования
  Future<List<Competition>> getFinishedCompetitions() async {
    final response = await _apiService.get('competitions/finished/');
    final results = response.data['results'] as List;
    return results.map((json) => Competition.fromJson(json)).toList();
  }

  // Получить этапы соревнования
  Future<List<Stage>> getCompetitionStages(int competitionId) async {
    try {
      final response = await _apiService.get('competitions/$competitionId/stages/');
      
      if (response.data is List) {
        return (response.data as List).map((json) => Stage.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        final results = response.data['results'] as List;
        return results.map((json) => Stage.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Ошибка загрузки этапов соревнования: $e');
      return [];
    }
  }

  // Получить заявки на соревнование
  // Используется endpoint из документации: applications/by_competition/?competition_id=X
  Future<List<Application>> getCompetitionApplications(int competitionId) async {
    try {
      // Используем endpoint из документации для единообразия
      final response = await _apiService.get(
        'applications/by_competition/',
        queryParameters: {'competition_id': competitionId},
      );
      
      if (response.data is List) {
        return (response.data as List).map((json) => Application.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        final results = response.data['results'] as List;
        return results.map((json) => Application.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Ошибка загрузки заявок соревнования: $e');
      // Fallback: попробуем альтернативный endpoint
      try {
        final response = await _apiService.get('competitions/$competitionId/applications/');
        if (response.data is List) {
          return (response.data as List).map((json) => Application.fromJson(json)).toList();
        } else if (response.data is Map && response.data.containsKey('results')) {
          final results = response.data['results'] as List;
          return results.map((json) => Application.fromJson(json)).toList();
        }
      } catch (_) {
        // Игнорируем ошибку fallback
      }
      return [];
    }
  }

  // Получить всех игроков соревнования
  Future<List<Player>> getCompetitionPlayers(int competitionId) async {
    try {
      final response = await _apiService.get('competitions/$competitionId/players/');
      
      if (response.data is List) {
        return (response.data as List).map((json) => Player.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        final results = response.data['results'] as List;
        return results.map((json) => Player.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Ошибка загрузки игроков соревнования: $e');
      return [];
    }
  }

  // Получить всех тренеров соревнования
  Future<List<Coach>> getCompetitionCoaches(int competitionId) async {
    try {
      final response = await _apiService.get('competitions/$competitionId/coaches/');
      
      if (response.data is List) {
        return (response.data as List).map((json) => Coach.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        final results = response.data['results'] as List;
        return results.map((json) => Coach.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Ошибка загрузки тренеров соревнования: $e');
      return [];
    }
  }

  // Получить всю статистику соревнования
  Future<List<Statistics>> getCompetitionStatistics(int competitionId) async {
    try {
      final response = await _apiService.get('competitions/$competitionId/statistics/');
      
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
      print('⚠️ Ошибка загрузки статистики соревнования: $e');
      return [];
    }
  }

  // Получить всех судей соревнования
  Future<List<Judge>> getCompetitionJudges(int competitionId) async {
    try {
      final response = await _apiService.get('competitions/$competitionId/judges/');
      final results = response.data['results'] as List;
      return results.map((json) => Judge.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  // Получить полную информацию о соревновании
  Future<Map<String, dynamic>> getCompetitionFullDetails(int competitionId) async {
    final response = await _apiService.get('competitions/$competitionId/full_details/');
    return response.data;
  }

  // Поиск соревнований
  Future<List<Competition>> searchCompetitions(String query) async {
    final response = await _apiService.get('competitions/search/', queryParameters: {'q': query});
    final results = response.data['results'] as List;
    return results.map((json) => Competition.fromJson(json)).toList();
  }

  // Добавить команду в соревнование через создание заявки
  Future<void> addTeamToCompetition(int competitionId, int teamId) async {
    try {
      // Получаем тренера команды (нужен для заявки)
      final coachResponse = await _apiService.get('teams/$teamId/coaches/');
      
      int? coachId;
      if (coachResponse.data is List && (coachResponse.data as List).isNotEmpty) {
        final coachesList = coachResponse.data as List;
        final firstCoach = coachesList[0];
        if (firstCoach is Map<String, dynamic>) {
          coachId = firstCoach['coach_id'];
        }
      }
      
      // Создаём заявку для добавления команды в соревнование
      await _apiService.post(
        'applications/',
        data: {
          'competition': competitionId,
          'team': teamId,
          if (coachId != null) 'coach': coachId,
          'application_status': 'approved', // Сразу одобряем
          'application_data': '', // Пустые данные заявки
        },
      );
    } catch (e) {
      print('Ошибка добавления команды в соревнование: $e');
      rethrow;
    }
  }

  // Удалить команду из соревнования через удаление заявки
  Future<void> removeTeamFromCompetition(int competitionId, int teamId) async {
    try {
      // Ищем заявку этой команды на это соревнование
      final response = await _apiService.get(
        'applications/by_competition/',
        queryParameters: {'competition_id': competitionId},
      );
      
      // Находим заявку с нужной командой
      final applications = response.data is List 
        ? response.data 
        : (response.data['results'] ?? []);
      
      for (var app in applications) {
        if (app['team'] == teamId) {
          // Удаляем заявку
          await _apiService.delete('applications/${app['application_id']}/');
          break;
        }
      }
    } catch (e) {
      print('Ошибка удаления команды из соревнования: $e');
      rethrow;
    }
  }
}
