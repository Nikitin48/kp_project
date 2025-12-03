import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

@singleton
class StorageService {
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userIdKey = 'user_id';
  static const String _usernameKey = 'username';
  static const String _userRoleKey = 'user_role';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  SharedPreferences get prefs {
    if (_prefs == null) {
      throw Exception('StorageService не инициализирован. Вызовите init() сначала.');
    }
    return _prefs!;
  }

  // === Токены ===

  /// Сохранить access token
  Future<bool> setAccessToken(String token) async {
    return await prefs.setString(_accessTokenKey, token);
  }

  /// Получить access token
  String? getAccessToken() {
    return prefs.getString(_accessTokenKey);
  }

  /// Сохранить refresh token
  Future<bool> setRefreshToken(String token) async {
    return await prefs.setString(_refreshTokenKey, token);
  }

  /// Получить refresh token
  String? getRefreshToken() {
    return prefs.getString(_refreshTokenKey);
  }

  /// Сохранить оба токена
  Future<void> setTokens(String accessToken, String refreshToken) async {
    await setAccessToken(accessToken);
    await setRefreshToken(refreshToken);
  }

  /// Удалить оба токена
  Future<void> clearTokens() async {
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
  }

  /// Проверить, есть ли валидный токен
  bool hasAccessToken() {
    final token = getAccessToken();
    return token != null && token.isNotEmpty;
  }

  // === Информация о пользователе ===

  /// Сохранить ID пользователя
  Future<bool> setUserId(int userId) async {
    return await prefs.setInt(_userIdKey, userId);
  }

  /// Получить ID пользователя
  int? getUserId() {
    return prefs.getInt(_userIdKey);
  }

  /// Сохранить username
  Future<bool> setUsername(String username) async {
    return await prefs.setString(_usernameKey, username);
  }

  /// Получить username
  String? getUsername() {
    return prefs.getString(_usernameKey);
  }

  /// Сохранить роль пользователя
  Future<bool> setUserRole(String role) async {
    return await prefs.setString(_userRoleKey, role);
  }

  /// Получить роль пользователя
  String? getUserRole() {
    return prefs.getString(_userRoleKey);
  }

  /// Очистить всю информацию о пользователе
  Future<void> clearUserData() async {
    await prefs.remove(_userIdKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_userRoleKey);
    await clearTokens();
  }

  /// Проверить, аутентифицирован ли пользователь
  bool isAuthenticated() {
    return hasAccessToken() && getUserId() != null;
  }

  // === Универсальные методы ===

  /// Сохранить строку
  Future<bool> setString(String key, String value) async {
    return await prefs.setString(key, value);
  }

  /// Получить строку
  String? getString(String key) {
    return prefs.getString(key);
  }

  /// Сохранить int
  Future<bool> setInt(String key, int value) async {
    return await prefs.setInt(key, value);
  }

  /// Получить int
  int? getInt(String key) {
    return prefs.getInt(key);
  }

  /// Сохранить bool
  Future<bool> setBool(String key, bool value) async {
    return await prefs.setBool(key, value);
  }

  /// Получить bool
  bool? getBool(String key) {
    return prefs.getBool(key);
  }

  /// Удалить значение по ключу
  Future<bool> remove(String key) async {
    return await prefs.remove(key);
  }

  /// Очистить все данные
  Future<bool> clear() async {
    return await prefs.clear();
  }

  /// Проверить, содержит ли ключ
  bool containsKey(String key) {
    return prefs.containsKey(key);
  }
}


