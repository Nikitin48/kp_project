import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/player.dart';
import 'package:basketmanager/core/services/api_service.dart';
import 'package:flutter/foundation.dart';

@singleton
class PlayerService {
  final ApiService _apiService;

  PlayerService(this._apiService);

  // Получить всех игроков
  Future<List<Player>> getPlayers({
    int? page,
    int? pageSize,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{};
    if (page != null) queryParams['page'] = page;
    if (pageSize != null) queryParams['page_size'] = pageSize;
    if (search != null && search.isNotEmpty) queryParams['q'] = search;

    final response = await _apiService.get('players/', queryParameters: queryParams);
    
    // Проверяем структуру ответа - может быть массив или объект с results
    List<dynamic> results;
    if (response.data is List) {
      results = response.data as List;
    } else if (response.data is Map && response.data['results'] != null) {
      results = response.data['results'] as List;
    } else {
      debugPrint('Unexpected response structure in getPlayers: ${response.data}');
      return [];
    }
    
    return results.map((json) => Player.fromJson(json)).toList();
  }

  // Получить игрока по ID
  Future<Player> getPlayer(int id) async {
    final response = await _apiService.get('players/$id/');
    return Player.fromJson(response.data);
  }

  // Частично обновить игрока
  Future<Player> patchPlayer(int id, Map<String, dynamic> data) async {
    final response = await _apiService.patch('players/$id/', data: data);
    return Player.fromJson(response.data);
  }

  // Поиск игроков
  Future<List<Player>> searchPlayers(String query) async {
    final response = await _apiService.get('players/search/', queryParameters: {'q': query});
    final results = response.data['results'] as List;
    return results.map((json) => Player.fromJson(json)).toList();
  }

  // Получить игроков команды
  Future<List<Player>> getPlayersByTeam(int teamId) async {
    final response = await _apiService.get('players/by_team/', queryParameters: {'team_id': teamId});
    debugPrint('Player API Response: ${response.data}');
    
    // Проверяем структуру ответа
    List results;
    if (response.data is List) {
      results = response.data;
    } else if (response.data is Map && response.data['results'] != null) {
      results = response.data['results'] as List;
    } else {
      debugPrint('Unexpected response structure: ${response.data}');
      return [];
    }
    
    debugPrint('Players to parse: $results');
    
    final players = <Player>[];
    for (var json in results) {
      try {
        debugPrint('Player JSON: $json');
        final player = Player.fromJson(json);
        players.add(player);
      } catch (e) {
        debugPrint('Error parsing player: $e');
        debugPrint('Player data: $json');
      }
    }
    
    return players;
  }

  // Создать игрока
  Future<Player> createPlayer(Player player) async {
    final response = await _apiService.post('players/', data: player.toJson());
    debugPrint('Create player response: ${response.data}');
    return Player.fromJson(response.data);
  }

  // Обновить игрока
  Future<Player> updatePlayer(Player player) async {
    final response = await _apiService.put('players/${player.id}/', data: player.toJson());
    debugPrint('Update player response: ${response.data}');
    return Player.fromJson(response.data);
  }

  // Удалить игрока
  Future<void> deletePlayer(int id) async {
    if (id <= 0) {
      throw Exception('Нельзя удалить игрока с невалидным ID: $id');
    }
    await _apiService.delete('players/$id/');
    debugPrint('Player $id deleted successfully');
  }

  // Получить отфильтрованных игроков
  Future<List<Player>> getFilteredPlayers({
    int? teamId,
    String? sortBy,
    String? order,
  }) async {
    final queryParams = <String, dynamic>{};
    if (teamId != null) queryParams['team_id'] = teamId;
    if (sortBy != null) queryParams['sort_by'] = sortBy;
    if (order != null) queryParams['order'] = order;

    final response = await _apiService.get('players/filtered/', queryParameters: queryParams);
    
    // Проверяем структуру ответа
    List<dynamic> results;
    if (response.data is List) {
      results = response.data as List;
    } else if (response.data is Map && response.data['results'] != null) {
      results = response.data['results'] as List;
    } else {
      debugPrint('Unexpected response structure in getFilteredPlayers: ${response.data}');
      return [];
    }
    
    return results.map((json) => Player.fromJson(json)).toList();
  }

}
