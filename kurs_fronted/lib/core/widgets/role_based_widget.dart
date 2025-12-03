import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:basketmanager/core/auth/auth_bloc.dart';
import 'package:basketmanager/core/auth/auth_state.dart';
import 'package:basketmanager/core/models/user.dart';
import 'package:basketmanager/core/services/permission_service.dart';
import 'package:basketmanager/core/di/injection.dart';

/// Виджет, который отображается только для определенных ролей
class RoleBasedWidget extends StatelessWidget {
  final List<UserRole> allowedRoles;
  final Widget child;
  final Widget? fallback;

  const RoleBasedWidget({
    super.key,
    required this.allowedRoles,
    required this.child,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is! AuthAuthenticated) {
          return fallback ?? const SizedBox.shrink();
        }

        final user = state.user;
        if (allowedRoles.contains(user.role)) {
          return child;
        }

        return fallback ?? const SizedBox.shrink();
      },
    );
  }
}

/// Виджет, который отображается только для администраторов
class AdminOnlyWidget extends StatelessWidget {
  final Widget child;
  final Widget? fallback;

  const AdminOnlyWidget({
    super.key,
    required this.child,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    return RoleBasedWidget(
      allowedRoles: const [UserRole.admin],
      fallback: fallback,
      child: child,
    );
  }
}

/// Виджет, который отображается для тренеров и админов
class CoachOrAdminWidget extends StatelessWidget {
  final Widget child;
  final Widget? fallback;

  const CoachOrAdminWidget({
    super.key,
    required this.child,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    return RoleBasedWidget(
      allowedRoles: const [UserRole.admin, UserRole.coach],
      fallback: fallback,
      child: child,
    );
  }
}

/// Виджет, который отображается для судей и админов
class JudgeOrAdminWidget extends StatelessWidget {
  final Widget child;
  final Widget? fallback;

  const JudgeOrAdminWidget({
    super.key,
    required this.child,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    return RoleBasedWidget(
      allowedRoles: const [UserRole.admin, UserRole.judge],
      fallback: fallback,
      child: child,
    );
  }
}

/// Виджет с проверкой прав доступа для конкретного действия
class PermissionBasedWidget extends StatelessWidget {
  final PermissionAction action;
  final PermissionResource resource;
  final Widget child;
  final Widget? fallback;
  final Map<String, dynamic>? context;

  const PermissionBasedWidget({
    super.key,
    required this.action,
    required this.resource,
    required this.child,
    this.fallback,
    this.context,
  });

  @override
  Widget build(BuildContext context) {
    final permissionService = getIt<PermissionService>();

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is! AuthAuthenticated) {
          return fallback ?? const SizedBox.shrink();
        }

        final user = state.user;
        final hasPermission = permissionService.canPerformAction(
          user: user,
          action: action,
          resource: resource,
          context: this.context,
        );

        if (hasPermission) {
          return child;
        }

        return fallback ?? const SizedBox.shrink();
      },
    );
  }
}

/// Билдер для создания виджетов с учетом прав пользователя
class UserPermissionBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, User user, PermissionService permissions) builder;

  const UserPermissionBuilder({
    super.key,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    final permissionService = getIt<PermissionService>();

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is! AuthAuthenticated) {
          return const SizedBox.shrink();
        }

        return builder(context, state.user, permissionService);
      },
    );
  }
}

/// Mixin для проверки прав в State классах
mixin PermissionMixin<T extends StatefulWidget> on State<T> {
  late final PermissionService _permissionService;

  @override
  void initState() {
    super.initState();
    _permissionService = getIt<PermissionService>();
  }

  /// Получить текущего пользователя
  User? get currentUser {
    final state = context.read<AuthBloc>().state;
    if (state is AuthAuthenticated) {
      return state.user;
    }
    return null;
  }

  /// Проверить, может ли пользователь выполнить действие
  bool canPerformAction({
    required PermissionAction action,
    required PermissionResource resource,
    Map<String, dynamic>? context,
  }) {
    final user = currentUser;
    if (user == null) return false;

    return _permissionService.canPerformAction(
      user: user,
      action: action,
      resource: resource,
      context: context,
    );
  }

  /// Проверить, является ли пользователь админом
  bool get isAdmin => currentUser?.isAdmin ?? false;

  /// Проверить, является ли пользователь тренером
  bool get isCoach => currentUser?.isCoach ?? false;

  /// Проверить, является ли пользователь игроком
  bool get isPlayer => currentUser?.isPlayer ?? false;

  /// Проверить, является ли пользователь судьей
  bool get isJudge => currentUser?.isJudge ?? false;
}

/// Виджет для отображения информации о роли пользователя
class RoleInfoWidget extends StatelessWidget {
  const RoleInfoWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final permissionService = getIt<PermissionService>();

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is! AuthAuthenticated) {
          return const SizedBox.shrink();
        }

        final user = state.user;
        final description = permissionService.getRoleDescription(user);
        final capabilities = permissionService.getRoleCapabilities(user);

        return Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _getRoleIcon(user.role),
                      size: 32,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.role.displayName,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            description,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  'Ваши возможности:',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ...capabilities.map((capability) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 20,
                        color: Colors.green[600],
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          capability,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                )),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _getRoleIcon(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return Icons.admin_panel_settings;
      case UserRole.coach:
        return Icons.sports;
      case UserRole.player:
        return Icons.sports_basketball;
      case UserRole.judge:
        return Icons.gavel;
    }
  }
}

