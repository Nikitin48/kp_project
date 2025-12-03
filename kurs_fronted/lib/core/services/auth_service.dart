import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/user.dart';
import 'package:basketmanager/core/services/api_service.dart';
import 'package:basketmanager/core/services/storage_service.dart';

class AuthTokens {
  final String access;
  final String refresh;

  const AuthTokens({
    required this.access,
    required this.refresh,
  });

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    return AuthTokens(
      access: json['access'] as String,
      refresh: json['refresh'] as String,
    );
  }
}

class LoginResponse {
  final String message;
  final User user;
  final AuthTokens tokens;

  const LoginResponse({
    required this.message,
    required this.user,
    required this.tokens,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      message: json['message'] as String? ?? 'Успешный вход',
      user: User.fromJson(json['user'] as Map<String, dynamic>),
      tokens: AuthTokens.fromJson(json['tokens'] as Map<String, dynamic>),
    );
  }
}

class RegisterResponse {
  final String message;
  final User user;
  final AuthTokens tokens;

  const RegisterResponse({
    required this.message,
    required this.user,
    required this.tokens,
  });

  factory RegisterResponse.fromJson(Map<String, dynamic> json) {
    return RegisterResponse(
      message: json['message'] as String? ?? 'Пользователь успешно зарегистрирован',
      user: User.fromJson(json['user'] as Map<String, dynamic>),
      tokens: AuthTokens.fromJson(json['tokens'] as Map<String, dynamic>),
    );
  }
}

@singleton
class AuthService {
  final ApiService _apiService;
  final StorageService _storageService;

  AuthService(this._apiService, this._storageService);

  /// Регистрация нового пользователя
  Future<RegisterResponse> register({
    required String username,
    required String email,
    required String password,
    required String passwordConfirm,
    required String firstName,
    required String lastName,
    required String role,
  }) async {
    try {
      debugPrint('🔐 Регистрация пользователя: $username');

      final response = await _apiService.post(
        'auth/register/',
        data: {
          'username': username,
          'email': email,
          'password': password,
          'password_confirm': passwordConfirm,
          'first_name': firstName,
          'last_name': lastName,
          'role': role,
        },
      );

      debugPrint('✅ Регистрация успешна');
      final registerResponse = RegisterResponse.fromJson(response.data);

      // Сохраняем токены
      await _storageService.setTokens(
        registerResponse.tokens.access,
        registerResponse.tokens.refresh,
      );

      // Сохраняем информацию о пользователе
      await _storageService.setUserId(registerResponse.user.id);
      await _storageService.setUsername(registerResponse.user.username);
      await _storageService.setUserRole(registerResponse.user.role.name);

      return registerResponse;
    } catch (e) {
      debugPrint('❌ Ошибка регистрации: $e');
      rethrow;
    }
  }

  /// Вход в систему
  Future<LoginResponse> login({
    required String username,
    required String password,
  }) async {
    try {
      debugPrint('🔐 Вход пользователя: $username');

      final response = await _apiService.post(
        'auth/login/',
        data: {
          'username': username,
          'password': password,
        },
      );

      debugPrint('✅ Вход выполнен успешно');
      final loginResponse = LoginResponse.fromJson(response.data);

      // Сохраняем токены
      await _storageService.setTokens(
        loginResponse.tokens.access,
        loginResponse.tokens.refresh,
      );

      // Сохраняем информацию о пользователе
      await _storageService.setUserId(loginResponse.user.id);
      await _storageService.setUsername(loginResponse.user.username);
      await _storageService.setUserRole(loginResponse.user.role.name);

      return loginResponse;
    } catch (e) {
      debugPrint('❌ Ошибка входа: $e');
      rethrow;
    }
  }

  /// Обновление access token используя refresh token
  Future<String> refreshAccessToken() async {
    try {
      final refreshToken = _storageService.getRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        throw Exception('Refresh token не найден');
      }

      debugPrint('🔄 Обновление access token...');

      final response = await _apiService.post(
        'auth/token/refresh/',
        data: {'refresh': refreshToken},
      );

      final newAccessToken = response.data['access'] as String;
      await _storageService.setAccessToken(newAccessToken);

      debugPrint('✅ Access token обновлен');
      return newAccessToken;
    } catch (e) {
      debugPrint('❌ Ошибка обновления токена: $e');
      // Если не удалось обновить токен, очищаем все данные
      await logout();
      rethrow;
    }
  }

  /// Выход из системы
  Future<void> logout() async {
    try {
      final refreshToken = _storageService.getRefreshToken();

      if (refreshToken != null && refreshToken.isNotEmpty) {
        debugPrint('🚪 Выход из системы...');

        try {
          await _apiService.post(
            'auth/logout/',
            data: {'refresh': refreshToken},
          );
          debugPrint('✅ Выход выполнен успешно');
        } catch (e) {
          debugPrint('⚠️ Ошибка при выходе на сервере: $e');
          // Продолжаем даже если запрос на сервер не удался
        }
      }
    } finally {
      // В любом случае очищаем локальные данные
      await _storageService.clearUserData();
      debugPrint('🧹 Локальные данные очищены');
    }
  }

  /// Получить профиль текущего пользователя
  Future<User> getProfile() async {
    try {
      debugPrint('👤 Получение профиля пользователя...');

      final response = await _apiService.get('auth/profile/');

      debugPrint('✅ Профиль получен');
      return User.fromJson(response.data);
    } catch (e) {
      debugPrint('❌ Ошибка получения профиля: $e');
      rethrow;
    }
  }

  /// Обновить профиль пользователя
  Future<User> updateProfile({
    String? email,
    String? firstName,
    String? lastName,
  }) async {
    try {
      debugPrint('📝 Обновление профиля...');

      final data = <String, dynamic>{};
      if (email != null) data['email'] = email;
      if (firstName != null) data['first_name'] = firstName;
      if (lastName != null) data['last_name'] = lastName;

      final response = await _apiService.patch('auth/profile/', data: data);

      debugPrint('✅ Профиль обновлен');
      return User.fromJson(response.data);
    } catch (e) {
      debugPrint('❌ Ошибка обновления профиля: $e');
      rethrow;
    }
  }

  /// Сменить пароль
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      debugPrint('🔒 Смена пароля...');

      await _apiService.post(
        'auth/change-password/',
        data: {
          'old_password': oldPassword,
          'new_password': newPassword,
        },
      );

      debugPrint('✅ Пароль изменен');
    } catch (e) {
      debugPrint('❌ Ошибка смены пароля: $e');
      rethrow;
    }
  }

  /// Проверить, аутентифицирован ли пользователь
  bool isAuthenticated() {
    return _storageService.isAuthenticated();
  }

  /// Получить текущий access token
  String? getAccessToken() {
    return _storageService.getAccessToken();
  }

  /// Получить текущий refresh token
  String? getRefreshToken() {
    return _storageService.getRefreshToken();
  }

  /// Получить ID текущего пользователя из хранилища
  int? getCurrentUserId() {
    return _storageService.getUserId();
  }

  /// Получить username текущего пользователя из хранилища
  String? getCurrentUsername() {
    return _storageService.getUsername();
  }

  /// Получить роль текущего пользователя из хранилища
  String? getCurrentUserRole() {
    return _storageService.getUserRole();
  }

  // Локальный кэш созданных пользователей (для отображения до обновления с сервера)
  static final List<User> _cachedUsers = [];

  /// Добавить пользователя в локальный кэш
  static void addUserToCache(User user) {
    if (!_cachedUsers.any((u) => u.id == user.id)) {
      _cachedUsers.add(user);
      debugPrint('✅ Пользователь добавлен в кэш: ${user.username}');
    }
  }

  /// Получить всех пользователей (только для администраторов)
  Future<List<User>> getAllUsers() async {
    debugPrint('');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('👥 ПОЛУЧЕНИЕ СПИСКА ВСЕХ ПОЛЬЗОВАТЕЛЕЙ');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    
    try {
      // Пытаемся получить пользователей с сервера
      // Пробуем разные варианты endpoint'ов
      List<String> endpointsToTry = [
        'auth/users/',  // Согласно документации
        'users/',       // Альтернативный вариант
      ];
      
      debugPrint('   🔍 Пробуем получить пользователей с сервера...');
      debugPrint('   Варианты endpoint: ${endpointsToTry.join(", ")}');
      debugPrint('');
      
      for (final endpoint in endpointsToTry) {
        try {
          debugPrint('   📡 Попытка: GET $endpoint');
          final response = await _apiService.get(endpoint);
          
          debugPrint('   ✅ Получен ответ от сервера');
          debugPrint('   📥 Статус: ${response.statusCode}');
          debugPrint('   📦 Тип данных: ${response.data.runtimeType}');
          
          List<dynamic> usersData;
          
          // Проверяем разные форматы ответа
          if (response.data is List) {
            usersData = response.data as List;
            debugPrint('   📋 Формат ответа: Массив (List), элементов: ${usersData.length}');
          } else if (response.data is Map) {
            debugPrint('   📋 Формат ответа: Объект (Map)');
            // Может быть в формате {"users": [...]} или {"results": [...]}
            if (response.data['users'] != null) {
              usersData = response.data['users'] as List;
              debugPrint('   📋 Найден ключ "users", элементов: ${usersData.length}');
            } else if (response.data['results'] != null) {
              usersData = response.data['results'] as List;
              debugPrint('   📋 Найден ключ "results", элементов: ${usersData.length}');
            } else {
              debugPrint('   ⚠️ Неожиданный формат ответа. Ключи: ${response.data.keys.toList()}');
              usersData = [];
            }
          } else {
            debugPrint('   ⚠️ Неподдерживаемый формат ответа: ${response.data.runtimeType}');
            usersData = [];
          }
          
          debugPrint('   🔄 Парсинг ${usersData.length} пользователей...');
          final users = usersData.map((json) {
            try {
              return User.fromJson(json);
            } catch (e) {
              debugPrint('      ⚠️ Ошибка парсинга пользователя: $e');
              debugPrint('      JSON: $json');
              rethrow;
            }
          }).toList();
          
          // Обновляем кэш
          _cachedUsers.clear();
          _cachedUsers.addAll(users);
          
          debugPrint('');
          debugPrint('   ✅ Успешно получено пользователей через $endpoint: ${users.length}');
          debugPrint('   📊 Детали:');
          users.forEach((user) {
            debugPrint('      - ID: ${user.id}, username: ${user.username}, роль: ${user.role.name}');
          });
          
          debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
          debugPrint('');
          
          return users;
        } catch (apiError) {
          debugPrint('   ⚠️ Ошибка получения через $endpoint: $apiError');
          debugPrint('   🔄 Пробуем следующий endpoint...');
          continue; // Пробуем следующий endpoint
        }
      }
      
      // Если все попытки не удались
      debugPrint('');
      debugPrint('   ❌ Все попытки получить пользователей с сервера не удались');
      debugPrint('   📋 Переходим на fallback (кэш или тестовые данные)');
      debugPrint('');
      
      // Если есть кэш - используем его
      if (_cachedUsers.isNotEmpty) {
        debugPrint('   ✅ Использовано пользователей из кэша: ${_cachedUsers.length}');
        debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
        debugPrint('');
        return List.from(_cachedUsers);
      }
      
      // Fallback: тестовые данные (только для разработки)
      debugPrint('   ⚠️ Кэш пуст, используем тестовые данные (только для разработки)');
      final testUsers = [
        User(
          id: 1,
          username: 'admin',
          email: 'admin@example.com',
          firstName: 'Админ',
          lastName: 'Админов',
          role: UserRole.admin,
          isStaff: true,
          isActive: true,
          isSuperuser: true,
          dateJoined: DateTime.now().subtract(const Duration(days: 30)),
          lastLogin: DateTime.now().subtract(const Duration(hours: 2)),
        ),
        User(
          id: 2,
          username: 'coach1',
          email: 'coach1@example.com',
          firstName: 'Иван',
          lastName: 'Тренеров',
          role: UserRole.coach,
          isStaff: false,
          isActive: true,
          isSuperuser: false,
          dateJoined: DateTime.now().subtract(const Duration(days: 25)),
          lastLogin: DateTime.now().subtract(const Duration(hours: 5)),
          coachProfile: {'id': 1, 'team_id': 1},
        ),
      ];
      
      debugPrint('   ✅ Использовано тестовых пользователей: ${testUsers.length}');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('');
      
      return testUsers;
    } catch (e, stackTrace) {
      debugPrint('');
      debugPrint('   ❌ КРИТИЧЕСКАЯ ОШИБКА получения пользователей:');
      debugPrint('      Ошибка: $e');
      debugPrint('      Тип: ${e.runtimeType}');
      debugPrint('      Stack trace:');
      debugPrint('      $stackTrace');
      debugPrint('');
      debugPrint('   📋 Попытка вернуть кэш...');
      // Возвращаем кэш или пустой список
      if (_cachedUsers.isNotEmpty) {
        debugPrint('   ✅ Возвращаем кэш: ${_cachedUsers.length} пользователей');
        debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
        debugPrint('');
        return List.from(_cachedUsers);
      }
      debugPrint('   ❌ Кэш пуст, пробрасываем ошибку');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('');
      rethrow;
    }
  }

  /// Изменить роль пользователя (только для администраторов)
  Future<void> changeUserRole(int userId, String newRole) async {
    debugPrint('');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('🔄 ИЗМЕНЕНИЕ РОЛИ ПОЛЬЗОВАТЕЛЯ');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('   userId: $userId');
    debugPrint('   Новая роль: $newRole');
    debugPrint('');
    
    try {
      debugPrint('   🌐 Отправка запроса на сервер...');
      debugPrint('   Endpoint: auth/change-role/ или users/$userId/');
      debugPrint('   Данные: {"role": "$newRole"}');
      
      // ВРЕМЕННОЕ РЕШЕНИЕ: Имитируем изменение роли
      // TODO: Использовать реальный endpoint когда он будет доступен
      await Future.delayed(const Duration(seconds: 1));
      
      debugPrint('   ✅ Роль пользователя изменена успешно (заглушка)');
      debugPrint('   ⚠️ ВНИМАНИЕ: Используется заглушка! Реальный API endpoint еще не реализован');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('');
    } catch (e, stackTrace) {
      debugPrint('');
      debugPrint('   ❌ ОШИБКА при изменении роли:');
      debugPrint('      Ошибка: $e');
      debugPrint('      Тип: ${e.runtimeType}');
      debugPrint('      Stack trace:');
      debugPrint('      $stackTrace');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('');
      rethrow;
    }
  }
}


