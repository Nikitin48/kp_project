import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:basketmanager/core/auth/auth_bloc.dart';
import 'package:basketmanager/core/auth/auth_event.dart';
import 'package:basketmanager/core/auth/auth_state.dart';
import 'package:basketmanager/core/models/user.dart';
import 'package:basketmanager/core/router/app_router.dart';
import 'package:gap/gap.dart';

@RoutePage()
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Профиль'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              // TODO: Навигация к редактированию профиля
            },
          ),
        ],
      ),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthUnauthenticated || state is AuthLoggedOut) {
            // Переход на страницу логина
            context.router.replaceAll([const LoginRoute()]);
          } else if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is AuthLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is! AuthAuthenticated) {
            return const Center(child: Text('Пользователь не аутентифицирован'));
          }

          final user = state.user;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Аватар
                Center(
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: Theme.of(context).primaryColor,
                    child: Text(
                      user.username[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 40,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const Gap(24),

                // Имя пользователя
                Text(
                  user.fullName,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const Gap(8),
                Text(
                  '@${user.username}',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.grey,
                      ),
                  textAlign: TextAlign.center,
                ),
                const Gap(8),
                Chip(
                  label: Text(user.role.displayName),
                  avatar: const Icon(Icons.assignment_ind, size: 18),
                  backgroundColor: _getRoleColor(user.role),
                ),
                const Gap(32),

                // Информация
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Информация',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Gap(16),
                        _buildInfoRow(
                          context,
                          icon: Icons.email,
                          label: 'Email',
                          value: user.email,
                        ),
                        const Gap(12),
                        _buildInfoRow(
                          context,
                          icon: Icons.person,
                          label: 'Имя',
                          value: user.firstName,
                        ),
                        const Gap(12),
                        _buildInfoRow(
                          context,
                          icon: Icons.person_outline,
                          label: 'Фамилия',
                          value: user.lastName,
                        ),
                        const Gap(12),
                        _buildInfoRow(
                          context,
                          icon: Icons.calendar_today,
                          label: 'Дата регистрации',
                          value: _formatDate(user.dateJoined),
                        ),
                        if (user.lastLogin != null) ...[
                          const Gap(12),
                          _buildInfoRow(
                            context,
                            icon: Icons.access_time,
                            label: 'Последний вход',
                            value: _formatDate(user.lastLogin!),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const Gap(16),

                // Профиль по роли
                if (user.coachProfile != null) _buildCoachProfile(context, user.coachProfile!),
                if (user.playerProfile != null) _buildPlayerProfile(context, user.playerProfile!),
                if (user.judgeProfile != null) _buildJudgeProfile(context, user.judgeProfile!),

                const Gap(16),

                // Кнопка выхода
                OutlinedButton.icon(
                  onPressed: () {
                    _showLogoutDialog(context);
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Выйти'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey),
        const Gap(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey,
                    ),
              ),
              const Gap(4),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCoachProfile(BuildContext context, Map<String, dynamic> profile) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Профиль тренера',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Gap(12),
            Text('ID команды: ${profile['team_id'] ?? 'Не назначена'}'),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerProfile(BuildContext context, Map<String, dynamic> profile) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Профиль игрока',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Gap(12),
            Text('ID команды: ${profile['team_id'] ?? 'Не назначена'}'),
          ],
        ),
      ),
    );
  }

  Widget _buildJudgeProfile(BuildContext context, Map<String, dynamic> profile) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Профиль судьи',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Gap(12),
            Text('Опыт: ${profile['judge_experience'] ?? 0} лет'),
          ],
        ),
      ),
    );
  }

  Color _getRoleColor(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return Colors.red.shade100;
      case UserRole.coach:
        return Colors.blue.shade100;
      case UserRole.player:
        return Colors.green.shade100;
      case UserRole.judge:
        return Colors.orange.shade100;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}.${date.month}.${date.year}';
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Выход'),
        content: const Text('Вы уверены, что хотите выйти из системы?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.read<AuthBloc>().add(const AuthLogoutRequested());
            },
            child: const Text(
              'Выйти',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

