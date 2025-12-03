import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/models/user.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Начальное состояние (проверка аутентификации)
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Состояние загрузки
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Состояние: пользователь аутентифицирован
class AuthAuthenticated extends AuthState {
  final User user;

  const AuthAuthenticated(this.user);

  @override
  List<Object?> get props => [user];
}

/// Состояние: пользователь не аутентифицирован
class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// Состояние ошибки
class AuthError extends AuthState {
  final String message;
  final AuthState? previousState;

  const AuthError(this.message, {this.previousState});

  @override
  List<Object?> get props => [message, previousState];
}

/// Состояние успешной регистрации (с сообщением)
class AuthRegistered extends AuthState {
  final User user;
  final String message;

  const AuthRegistered(this.user, this.message);

  @override
  List<Object?> get props => [user, message];
}

/// Состояние успешного входа (с сообщением)
class AuthLoggedIn extends AuthState {
  final User user;
  final String message;

  const AuthLoggedIn(this.user, this.message);

  @override
  List<Object?> get props => [user, message];
}

/// Состояние успешного выхода
class AuthLoggedOut extends AuthState {
  const AuthLoggedOut();
}

/// Состояние успешного обновления профиля
class AuthProfileUpdated extends AuthState {
  final User user;
  final String message;

  const AuthProfileUpdated(this.user, this.message);

  @override
  List<Object?> get props => [user, message];
}

/// Состояние успешной смены пароля
class AuthPasswordChanged extends AuthState {
  final User user;
  final String message;

  const AuthPasswordChanged(this.user, this.message);

  @override
  List<Object?> get props => [user, message];
}


