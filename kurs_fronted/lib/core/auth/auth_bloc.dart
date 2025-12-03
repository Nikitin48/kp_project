import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/auth/auth_event.dart';
import 'package:basketmanager/core/auth/auth_state.dart';
import 'package:basketmanager/core/services/auth_service.dart';

@singleton
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthService _authService;

  AuthBloc(this._authService) : super(const AuthInitial()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthLoginRequested>(_onAuthLoginRequested);
    on<AuthRegisterRequested>(_onAuthRegisterRequested);
    on<AuthLogoutRequested>(_onAuthLogoutRequested);
    on<AuthProfileUpdateRequested>(_onAuthProfileUpdateRequested);
    on<AuthPasswordChangeRequested>(_onAuthPasswordChangeRequested);
    on<AuthProfileRefreshRequested>(_onAuthProfileRefreshRequested);
  }

  /// Проверка статуса аутентификации при запуске
  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      debugPrint('🔍 Проверка статуса аутентификации...');
      emit(const AuthLoading());

      if (_authService.isAuthenticated()) {
        // Пытаемся получить профиль пользователя
        try {
          final user = await _authService.getProfile();
          debugPrint('✅ Пользователь аутентифицирован: ${user.username}');
          emit(AuthAuthenticated(user));
        } catch (e) {
          // Если токен невалидный, очищаем данные
          debugPrint('⚠️ Токен невалидный, очищаем данные');
          await _authService.logout();
          emit(const AuthUnauthenticated());
        }
      } else {
        debugPrint('ℹ️ Пользователь не аутентифицирован');
        emit(const AuthUnauthenticated());
      }
    } catch (e) {
      debugPrint('❌ Ошибка проверки аутентификации: $e');
      emit(AuthError('Ошибка проверки аутентификации: $e'));
    }
  }

  /// Обработка входа
  Future<void> _onAuthLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      debugPrint('🔐 Попытка входа: ${event.username}');
      emit(const AuthLoading());

      final response = await _authService.login(
        username: event.username,
        password: event.password,
      );

      debugPrint('✅ Вход выполнен успешно: ${response.user.username}');
      emit(AuthLoggedIn(response.user, response.message));
      
      // Переход в состояние аутентифицирован
      emit(AuthAuthenticated(response.user));
    } catch (e) {
      debugPrint('❌ Ошибка входа: $e');
      final errorMessage = _extractErrorMessage(e);
      emit(AuthError(errorMessage, previousState: const AuthUnauthenticated()));
      emit(const AuthUnauthenticated());
    }
  }

  /// Обработка регистрации
  Future<void> _onAuthRegisterRequested(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      debugPrint('📝 Попытка регистрации: ${event.username}');
      emit(const AuthLoading());

      final response = await _authService.register(
        username: event.username,
        email: event.email,
        password: event.password,
        passwordConfirm: event.passwordConfirm,
        firstName: event.firstName,
        lastName: event.lastName,
        role: event.role,
      );

      debugPrint('✅ Регистрация выполнена успешно: ${response.user.username}');
      emit(AuthRegistered(response.user, response.message));
      
      // Переход в состояние аутентифицирован
      emit(AuthAuthenticated(response.user));
    } catch (e) {
      debugPrint('❌ Ошибка регистрации: $e');
      final errorMessage = _extractErrorMessage(e);
      emit(AuthError(errorMessage, previousState: const AuthUnauthenticated()));
      emit(const AuthUnauthenticated());
    }
  }

  /// Обработка выхода
  Future<void> _onAuthLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      debugPrint('🚪 Выполнение выхода...');
      emit(const AuthLoading());

      await _authService.logout();

      debugPrint('✅ Выход выполнен успешно');
      emit(const AuthLoggedOut());
      emit(const AuthUnauthenticated());
    } catch (e) {
      debugPrint('❌ Ошибка выхода: $e');
      // Даже при ошибке переводим в неаутентифицированное состояние
      emit(const AuthUnauthenticated());
    }
  }

  /// Обработка обновления профиля
  Future<void> _onAuthProfileUpdateRequested(
    AuthProfileUpdateRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      debugPrint('📝 Обновление профиля...');
      
      emit(const AuthLoading());

      final user = await _authService.updateProfile(
        email: event.email,
        firstName: event.firstName,
        lastName: event.lastName,
      );

      debugPrint('✅ Профиль обновлен успешно');
      emit(AuthProfileUpdated(user, 'Профиль успешно обновлен'));
      emit(AuthAuthenticated(user));
    } catch (e) {
      debugPrint('❌ Ошибка обновления профиля: $e');
      final errorMessage = _extractErrorMessage(e);
      
      // Возвращаемся в предыдущее состояние
      if (state is AuthLoading) {
        emit(AuthError(errorMessage));
      }
      
      // Перезагружаем профиль
      add(const AuthProfileRefreshRequested());
    }
  }

  /// Обработка смены пароля
  Future<void> _onAuthPasswordChangeRequested(
    AuthPasswordChangeRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      debugPrint('🔒 Смена пароля...');
      
      emit(const AuthLoading());

      await _authService.changePassword(
        oldPassword: event.oldPassword,
        newPassword: event.newPassword,
      );

      // Получаем актуальный профиль
      final user = await _authService.getProfile();

      debugPrint('✅ Пароль изменен успешно');
      emit(AuthPasswordChanged(user, 'Пароль успешно изменен'));
      emit(AuthAuthenticated(user));
    } catch (e) {
      debugPrint('❌ Ошибка смены пароля: $e');
      final errorMessage = _extractErrorMessage(e);
      emit(AuthError(errorMessage));
      
      // Перезагружаем профиль
      add(const AuthProfileRefreshRequested());
    }
  }

  /// Обработка перезагрузки профиля
  Future<void> _onAuthProfileRefreshRequested(
    AuthProfileRefreshRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      debugPrint('🔄 Перезагрузка профиля...');

      if (!_authService.isAuthenticated()) {
        emit(const AuthUnauthenticated());
        return;
      }

      final user = await _authService.getProfile();
      debugPrint('✅ Профиль перезагружен');
      emit(AuthAuthenticated(user));
    } catch (e) {
      debugPrint('❌ Ошибка перезагрузки профиля: $e');
      emit(const AuthUnauthenticated());
    }
  }

  /// Извлечение сообщения об ошибке из exception
  String _extractErrorMessage(dynamic error) {
    if (error is Exception) {
      final message = error.toString();
      // Убираем префикс "Exception: "
      if (message.startsWith('Exception: ')) {
        return message.substring(11);
      }
      return message;
    }
    return error.toString();
  }
}

