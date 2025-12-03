import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/team.dart';
import 'package:basketmanager/core/services/api_service.dart';

@singleton
class TeamService {
  final ApiService _apiService;

  TeamService(this._apiService);

  // Получить все команды
  Future<List<Team>> getTeams({
    int? page,
    int? pageSize,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{};
    if (page != null) queryParams['page'] = page;
    if (pageSize != null) queryParams['page_size'] = pageSize;
    if (search != null && search.isNotEmpty) queryParams['q'] = search;

    final response = await _apiService.get('teams/', queryParameters: queryParams);
    
    // Отладочная информация
    debugPrint('API Response: ${response.data}');
    
    // Проверяем структуру ответа
    if (response.data is List) {
      // Если ответ - это массив
      final results = response.data as List;
      return results.map((json) {
        debugPrint('Team JSON: $json');
        return Team.fromJson(json);
      }).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      // Если ответ содержит поле results
      final results = response.data['results'] as List;
      return results.map((json) {
        debugPrint('Team JSON: $json');
        return Team.fromJson(json);
      }).toList();
    } else {
      // Если структура неожиданная
      debugPrint('Unexpected response structure: ${response.data}');
      return [];
    }
  }

  // Получить команду по ID
  Future<Team> getTeam(int id) async {
    final response = await _apiService.get('teams/$id/');
    return Team.fromJson(response.data);
  }

  // Создать команду
  Future<Team> createTeam(Team team) async {
    final response = await _apiService.post('teams/', data: team.toJson());
    return Team.fromJson(response.data);
  }

  // Обновить команду
  Future<Team> updateTeam(int id, Team team) async {
    final response = await _apiService.put('teams/$id/', data: team.toJson());
    return Team.fromJson(response.data);
  }

  // Частично обновить команду
  Future<Team> patchTeam(int id, Map<String, dynamic> data) async {
    final response = await _apiService.patch('teams/$id/', data: data);
    return Team.fromJson(response.data);
  }

  // Удалить команду
  Future<void> deleteTeam(int id) async {
    if (id <= 0) {
      throw Exception('Нельзя удалить команду с невалидным ID: $id');
    }
    await _apiService.delete('teams/$id/');
  }

  // Поиск команд с расширенными возможностями
  Future<List<Team>> searchTeams(String query) async {
    // Используем тот же endpoint что и для получения команд, но с параметром поиска
    return await getTeams(search: query);
  }

  // Расширенный поиск команд с пагинацией и сортировкой
  Future<Map<String, dynamic>> searchTeamsAdvanced({
    String? query,
    String? city,
    String? sort,
    String? order,
    int? page,
    int? pageSize,
  }) async {
    final queryParams = <String, dynamic>{};
    if (query != null && query.isNotEmpty) queryParams['q'] = query;
    if (city != null && city.isNotEmpty) queryParams['city'] = city;
    if (sort != null) queryParams['sort'] = sort;
    if (order != null) queryParams['order'] = order;
    if (page != null) queryParams['page'] = page;
    if (pageSize != null) queryParams['page_size'] = pageSize;

    final response = await _apiService.get('teams/search/', queryParameters: queryParams);
    
    debugPrint('Advanced Search Response: ${response.data}');
    
    final List<Team> teams = [];
    if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      teams.addAll(results.map((json) => Team.fromJson(json)));
    }
    
    return {
      'teams': teams,
      'count': response.data['count'] ?? teams.length,
      'page': response.data['page'] ?? page ?? 1,
      'page_size': response.data['page_size'] ?? pageSize ?? 20,
      'total_pages': response.data['total_pages'] ?? 1,
      'has_next': response.data['has_next'] ?? false,
      'has_previous': response.data['has_previous'] ?? false,
    };
  }

  // Поиск команд по имени игрока
  Future<List<Team>> searchTeamsByPlayer(String playerName) async {
    final response = await _apiService.get(
      'teams/search_by_player/',
      queryParameters: {'player_name': playerName},
    );
    
    debugPrint('Search by Player Response: ${response.data}');
    
    if (response.data is List) {
      return (response.data as List).map((json) => Team.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Team.fromJson(json)).toList();
    }
    
    return [];
  }

  // Поиск команд по имени тренера
  Future<List<Team>> searchTeamsByCoach(String coachName) async {
    final response = await _apiService.get(
      'teams/search_by_coach/',
      queryParameters: {'coach_name': coachName},
    );
    
    debugPrint('Search by Coach Response: ${response.data}');
    
    if (response.data is List) {
      return (response.data as List).map((json) => Team.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Team.fromJson(json)).toList();
    }
    
    return [];
  }

  // Расширенный поиск с множественными критериями
  Future<List<Team>> advancedSearchTeams({
    String? query,
    String? city,
    bool? hasPlayers,
    bool? hasCoaches,
    int? minPlayers,
    int? maxPlayers,
  }) async {
    final queryParams = <String, dynamic>{};
    if (query != null && query.isNotEmpty) queryParams['q'] = query;
    if (city != null && city.isNotEmpty) queryParams['city'] = city;
    if (hasPlayers != null) queryParams['has_players'] = hasPlayers;
    if (hasCoaches != null) queryParams['has_coaches'] = hasCoaches;
    if (minPlayers != null) queryParams['min_players'] = minPlayers;
    if (maxPlayers != null) queryParams['max_players'] = maxPlayers;

    final response = await _apiService.get('teams/advanced_search/', queryParameters: queryParams);
    
    debugPrint('Advanced Search Response: ${response.data}');
    
    if (response.data is List) {
      return (response.data as List).map((json) => Team.fromJson(json)).toList();
    } else if (response.data is Map && response.data['results'] != null) {
      final results = response.data['results'] as List;
      return results.map((json) => Team.fromJson(json)).toList();
    }
    
    return [];
  }
}
