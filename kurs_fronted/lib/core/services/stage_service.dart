import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/stage.dart';
import 'package:basketmanager/core/services/api_service.dart';

@singleton
class StageService {
  final ApiService _apiService;

  StageService(this._apiService);

  // Получить все этапы
  Future<List<Stage>> getStages() async {
    try {
      final response = await _apiService.get('stages/');
      if (response.data is List) {
        return (response.data as List).map((json) => Stage.fromJson(json)).toList();
      } else if (response.data is Map && response.data.containsKey('results')) {
        final results = response.data['results'] as List;
        return results.map((json) => Stage.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Ошибка загрузки этапов: $e');
      return [];
    }
  }

  // Получить этап по ID
  Future<Stage?> getStage(int id) async {
    try {
      final response = await _apiService.get('stages/$id/');
      return Stage.fromJson(response.data);
    } catch (e) {
      print('Ошибка загрузки этапа $id: $e');
      return null;
    }
  }

  // Создать этап
  Future<Stage?> createStage(Stage stage) async {
    try {
      final response = await _apiService.post('stages/', data: stage.toJson());
      return Stage.fromJson(response.data);
    } catch (e) {
      print('Ошибка создания этапа: $e');
      return null;
    }
  }

  // Обновить этап
  Future<Stage?> updateStage(int id, Stage stage) async {
    try {
      final response = await _apiService.put('stages/$id/', data: stage.toJson());
      return Stage.fromJson(response.data);
    } catch (e) {
      print('Ошибка обновления этапа: $e');
      return null;
    }
  }

  // Удалить этап
  Future<bool> deleteStage(int id) async {
    try {
      await _apiService.delete('stages/$id/');
      return true;
    } catch (e) {
      print('Ошибка удаления этапа: $e');
      return false;
    }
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
}


