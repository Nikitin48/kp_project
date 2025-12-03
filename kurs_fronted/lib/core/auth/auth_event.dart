import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Событие проверки статуса аутентификации при запуске приложения
class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

/// Событие входа
class AuthLoginRequested extends AuthEvent {
  final String username;
  final String password;

  const AuthLoginRequested({
    required this.username,
    required this.password,
  });

  @override
  List<Object?> get props => [username, password];
}

/// Событие регистрации
class AuthRegisterRequested extends AuthEvent {
  final String username;
  final String email;
  final String password;
  final String passwordConfirm;
  final String firstName;
  final String lastName;
  final String role;

  const AuthRegisterRequested({
    required this.username,
    required this.email,
    required this.password,
    required this.passwordConfirm,
    required this.firstName,
    required this.lastName,
    required this.role,
  });

  @override
  List<Object?> get props => [
        username,
        email,
        password,
        passwordConfirm,
        firstName,
        lastName,
        role,
      ];
}

/// Событие выхода
class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

/// Событие обновления профиля
class AuthProfileUpdateRequested extends AuthEvent {
  final String? email;
  final String? firstName;
  final String? lastName;

  const AuthProfileUpdateRequested({
    this.email,
    this.firstName,
    this.lastName,
  });

  @override
  List<Object?> get props => [email, firstName, lastName];
}

/// Событие смены пароля
class AuthPasswordChangeRequested extends AuthEvent {
  final String oldPassword;
  final String newPassword;

  const AuthPasswordChangeRequested({
    required this.oldPassword,
    required this.newPassword,
  });

  @override
  List<Object?> get props => [oldPassword, newPassword];
}

/// Событие перезагрузки профиля
class AuthProfileRefreshRequested extends AuthEvent {
  const AuthProfileRefreshRequested();
}


