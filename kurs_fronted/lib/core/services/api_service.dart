import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/services/storage_service.dart';

@singleton
class ApiService {
  late final Dio _dio;
  final StorageService _storageService;
  
  // Флаг для предотвращения циклического обновления токена
  bool _isRefreshing = false;

  ApiService(this._storageService) {
    _dio = Dio(BaseOptions(
      baseUrl: 'http://localhost:8000/api/',
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
      },
    ));

    // Interceptor для добавления токена к каждому запросу
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Не добавляем токен для auth эндпоинтов (кроме logout, profile, change-password, change-role, users)
          final isAuthEndpoint = options.path.startsWith('auth/');
          final needsToken = !isAuthEndpoint || 
                           options.path.contains('logout') || 
                           options.path.contains('profile') ||
                           options.path.contains('change-password') ||
                           options.path.contains('change-role') ||
                           options.path.contains('users/'); // Для получения списка пользователей и изменения ролей

          if (needsToken) {
            final token = _storageService.getAccessToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
              debugPrint('🔑 Добавлен токен к запросу: ${options.path}');
            }
          }

          return handler.next(options);
        },
        onError: (error, handler) async {
          // Автоматическое обновление токена при ошибке 401
          if (error.response?.statusCode == 401 && !_isRefreshing) {
            debugPrint('🔄 Получена ошибка 401, пытаемся обновить токен...');
            
            _isRefreshing = true;

            try {
              final refreshToken = _storageService.getRefreshToken();
              
              if (refreshToken == null || refreshToken.isEmpty) {
                debugPrint('❌ Refresh token не найден');
                _storageService.clearUserData();
                return handler.reject(error);
              }

              // Обновляем токен
              final response = await _dio.post(
                'auth/token/refresh/',
                data: {'refresh': refreshToken},
              );

              final newAccessToken = response.data['access'] as String;
              await _storageService.setAccessToken(newAccessToken);
              
              debugPrint('✅ Токен успешно обновлен');

              // Повторяем оригинальный запрос с новым токеном
              final opts = error.requestOptions;
              opts.headers['Authorization'] = 'Bearer $newAccessToken';
              
              final retryResponse = await _dio.fetch(opts);
              return handler.resolve(retryResponse);
            } catch (e) {
              debugPrint('❌ Ошибка обновления токена: $e');
              _storageService.clearUserData();
              return handler.reject(error);
            } finally {
              _isRefreshing = false;
            }
          }

          return handler.next(error);
        },
      ),
    );

    // Log interceptor (добавляем последним)
    _dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      logPrint: (object) => debugPrint(object.toString()),
    ));
  }

  Dio get dio => _dio;

  // GET запрос
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
      );
    } catch (e) {
      rethrow;
    }
  }

  // POST запрос
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } catch (e) {
      rethrow;
    }
  }

  // PUT запрос
  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } catch (e) {
      rethrow;
    }
  }

  // PATCH запрос
  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } catch (e) {
      rethrow;
    }
  }

  // DELETE запрос
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } catch (e) {
      rethrow;
    }
  }
}
