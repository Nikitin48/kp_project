import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/judge.dart';
import 'package:basketmanager/core/services/api_service.dart';

@singleton
class JudgeService {
  final ApiService _apiService;

  JudgeService(this._apiService);

  // Получить всех судей
  Future<List<Judge>> getJudges({
    int? page,
    int? pageSize,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{};
    if (page != null) queryParams['page'] = page;
    if (pageSize != null) queryParams['page_size'] = pageSize;
    if (search != null && search.isNotEmpty) queryParams['q'] = search;

    final response = await _apiService.get('judges/', queryParameters: queryParams);
    
    // Проверяем структуру ответа
    List<dynamic> results;
    if (response.data is List) {
      results = response.data as List;
    } else if (response.data is Map && response.data['results'] != null) {
      results = response.data['results'] as List;
    } else {
      return [];
    }
    
    return results.map((json) => Judge.fromJson(json)).toList();
  }

  // Получить судью по ID
  Future<Judge> getJudge(int id) async {
    final response = await _apiService.get('judges/$id/');
    return Judge.fromJson(response.data);
  }

  // Создать судью
  Future<Judge> createJudge(Judge judge) async {
    final response = await _apiService.post('judges/', data: judge.toJson());
    return Judge.fromJson(response.data);
  }

  // Обновить судью
  Future<Judge> updateJudge(int id, Judge judge) async {
    final response = await _apiService.put('judges/$id/', data: judge.toJson());
    return Judge.fromJson(response.data);
  }

  // Частично обновить судью
  Future<Judge> patchJudge(int id, Map<String, dynamic> data) async {
    final response = await _apiService.patch('judges/$id/', data: data);
    return Judge.fromJson(response.data);
  }

  // Удалить судью
  Future<void> deleteJudge(int id) async {
    await _apiService.delete('judges/$id/');
  }

  // Поиск судей по имени
  Future<List<Judge>> searchJudges(String query) async {
    final response = await _apiService.get('judges/search/', queryParameters: {'q': query});
    
    // Проверяем структуру ответа
    List<dynamic> results;
    if (response.data is List) {
      results = response.data as List;
    } else if (response.data is Map && response.data['results'] != null) {
      results = response.data['results'] as List;
    } else {
      return [];
    }
    
    return results.map((json) => Judge.fromJson(json)).toList();
  }

  // Получить детальную информацию о судье с назначениями
  Future<Judge> getJudgeDetails(int judgeId) async {
    final response = await _apiService.get('judges/$judgeId/');
    return Judge.fromJson(response.data);
  }

  // Получить отфильтрованных судей
  Future<List<Judge>> getFilteredJudges({
    String? sortBy,
    String? order,
  }) async {
    final queryParams = <String, dynamic>{};
    if (sortBy != null) queryParams['sort_by'] = sortBy;
    if (order != null) queryParams['order'] = order;

    final response = await _apiService.get('judges/filtered/', queryParameters: queryParams);
    
    // Проверяем структуру ответа
    List<dynamic> results;
    if (response.data is List) {
      results = response.data as List;
    } else if (response.data is Map && response.data['results'] != null) {
      results = response.data['results'] as List;
    } else {
      return [];
    }
    
    return results.map((json) => Judge.fromJson(json)).toList();
  }

}
