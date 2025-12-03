import 'package:auto_route/auto_route.dart';
import 'package:basketmanager/core/router/app_router.dart';
import 'package:basketmanager/core/auth/auth_bloc.dart';
import 'package:basketmanager/core/auth/auth_state.dart';
import 'package:basketmanager/core/widgets/role_based_widget.dart';
import 'package:basketmanager/core/models/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@RoutePage()
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AutoTabsRouter(
      routes: [
        TeamsRoute(),
        CompetitionsRoute(),
      ],
      builder: (context, child) {
        final tabsRouter = AutoTabsRouter.of(context);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Баскетбол'),
            toolbarHeight: 48.0,
            actions: [
              // Кнопка перехода к профилю
              IconButton(
                icon: const Icon(Icons.person),
                onPressed: () {
                  context.router.push(const ProfileRoute());
                },
              ),
            ],
          ),
          drawer: BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              // Получаем информацию о пользователе из состояния
              final user = state is AuthAuthenticated ? state.user : null;

              return Drawer(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    // DrawerHeader с информацией о пользователе
                    DrawerHeader(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.white,
                            child: Text(
                              user?.username.substring(0, 1).toUpperCase() ?? '?',
                              style: TextStyle(
                                fontSize: 24,
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            user?.fullName ?? 'Пользователь',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user?.role.displayName ?? '',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Профиль
                    ListTile(
                      leading: const Icon(Icons.person),
                      title: const Text('Профиль'),
                      onTap: () {
                        Navigator.pop(context);
                        context.router.push(const ProfileRoute());
                      },
                    ),
                    
                    const Divider(),
                    
                    // Заявки (разные для разных ролей, но не для судей)
                    if (user?.isAdmin == true)
                      ListTile(
                        leading: const Icon(Icons.description),
                        title: const Text('Управление заявками'),
                        onTap: () {
                          Navigator.pop(context);
                          context.router.push(const ApplicationsRoute());
                        },
                      )
                    else if (user?.isCoach == true)
                      ListTile(
                        leading: const Icon(Icons.description),
                        title: const Text('Мои заявки'),
                        onTap: () {
                          Navigator.pop(context);
                          context.router.push(const MyApplicationsRoute());
                        },
                      ),
                    
                    const Divider(),
                    
                    // Назначение судей (только для админов)
                    AdminOnlyWidget(
                      child: ListTile(
                        leading: const Icon(Icons.gavel),
                        title: const Text('Назначение судей'),
                        onTap: () {
                          Navigator.pop(context);
                          context.router.push(const JudgingManagementRoute());
                        },
                      ),
                    ),
                    
                    // Управление тренерами (не для игроков и тренеров)
                    if (user?.isPlayer != true && user?.isCoach != true)
                      ListTile(
                        leading: const Icon(Icons.sports),
                        title: const Text('Тренеры'),
                        onTap: () {
                          Navigator.pop(context);
                          context.router.push(const CoachesRoute());
                        },
                      ),
                    
                    // Управление игроками (не для игроков и тренеров)
                    if (user?.isPlayer != true && user?.isCoach != true)
                      ListTile(
                        leading: const Icon(Icons.sports_basketball),
                        title: const Text('Игроки'),
                        onTap: () {
                          Navigator.pop(context);
                          context.router.push(const PlayersRoute());
                        },
                      ),
                    
                    // Управление судьями (не для игроков и тренеров)
                    if (user?.isPlayer != true && user?.isCoach != true)
                      ListTile(
                        leading: const Icon(Icons.gavel),
                        title: const Text('Судьи'),
                        onTap: () {
                          Navigator.pop(context);
                          context.router.push(const JudgesRoute());
                        },
                      ),
                    
                    // Управление пользователями (только для администраторов)
                    AdminOnlyWidget(
                      child: ListTile(
                        leading: const Icon(Icons.people),
                        title: const Text('Управление пользователями'),
                        onTap: () {
                          Navigator.pop(context);
                          context.router.push(const UsersManagementRoute());
                        },
                      ),
                    ),
                    
                    // PDF отчеты (только для администраторов)
                    AdminOnlyWidget(
                      child: ListTile(
                        leading: const Icon(Icons.picture_as_pdf),
                        title: const Text('PDF отчеты'),
                        onTap: () {
                          Navigator.pop(context);
                          context.router.push(const ReportsRoute());
                        },
                      ),
                    ),
                    
                    const Divider(),
                    
                    // Информация о роли
                    ListTile(
                      leading: Icon(
                        _getRoleIcon(user?.role ?? UserRole.player),
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(
                        'Ваша роль: ${user?.role.displayName ?? ""}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(_getRoleDescription(user)),
                    ),
                  ],
                ),
              );
            },
          ),
          body: child,
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: tabsRouter.activeIndex,
            onTap: tabsRouter.setActiveIndex,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.group),
                label: 'Команды',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.emoji_events),
                label: 'Соревнования',
              ),
            ],
            selectedItemColor: Theme.of(context).colorScheme.primary,
            unselectedItemColor: Colors.grey,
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

  String _getRoleDescription(User? user) {
    if (user == null) return '';
    
    switch (user.role) {
      case UserRole.admin:
        return 'Полный доступ ко всем функциям';
      case UserRole.coach:
        return 'Управление командой и заявками';
      case UserRole.player:
        return 'Просмотр статистики';
      case UserRole.judge:
        return 'Внесение результатов матчей';
    }
  }
}


