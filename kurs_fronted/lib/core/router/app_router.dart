import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:basketmanager/features/teams/presentation/teams_page.dart';
import 'package:basketmanager/features/teams/presentation/team_details_page.dart';
import 'package:basketmanager/features/competitions/presentation/competitions_page.dart';
import 'package:basketmanager/features/competitions/presentation/competition_details_page.dart';
import 'package:basketmanager/features/home/presentation/home_page.dart';
import 'package:basketmanager/features/applications/presentation/applications_page.dart';
import 'package:basketmanager/features/applications/presentation/my_applications_page.dart';
import 'package:basketmanager/features/judging/presentation/judging_management_page.dart';
import 'package:basketmanager/features/judging/presentation/judges_statistics_page.dart';
import 'package:basketmanager/features/judging/presentation/judges_page.dart';
import 'package:basketmanager/features/coaches/presentation/coaches_page.dart';
import 'package:basketmanager/features/players/presentation/players_page.dart';
import 'package:basketmanager/features/auth/presentation/login_page.dart';
import 'package:basketmanager/features/auth/presentation/register_page.dart';
import 'package:basketmanager/features/auth/presentation/profile_page.dart';
import 'package:basketmanager/features/users/presentation/users_management_page.dart';
import 'package:basketmanager/features/reports/presentation/reports_page.dart';
import 'package:basketmanager/features/notifications/presentation/notifications_page.dart';
import 'package:basketmanager/core/router/auth_guard.dart';

part 'app_router.gr.dart';

@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends RootStackRouter {
  AppRouter({super.navigatorKey});

  // Создаем экземпляр AuthGuard
  final authGuard = AuthGuard();

  @override
  final List<AutoRoute> routes = [
    // Публичные маршруты (без защиты)
    AutoRoute(
      page: LoginRoute.page,
      path: '/login',
      initial: true,
    ),
    AutoRoute(
      page: RegisterRoute.page,
      path: '/register',
    ),

    // Защищенные маршруты (требуют аутентификации)
    AutoRoute(
      page: HomeRoute.page,
      path: '/',
      guards: [AuthGuard()],
      children: [
        AutoRoute(page: TeamsRoute.page, path: 'teams', initial: true),
        AutoRoute(page: CompetitionsRoute.page, path: 'competitions'),
      ],
    ),

    // Профиль пользователя
    AutoRoute(
      page: ProfileRoute.page,
      path: '/profile',
      guards: [AuthGuard()],
    ),

    // Страница деталей команды
    AutoRoute(
      page: TeamDetailsRoute.page,
      path: '/team/:teamId',
      guards: [AuthGuard()],
    ),

    // Страница деталей соревнования
    AutoRoute(
      page: CompetitionDetailsRoute.page,
      path: '/competition/:competitionId',
      guards: [AuthGuard()],
    ),

    // Страница управления заявками (для админов)
    AutoRoute(
      page: ApplicationsRoute.page,
      path: '/applications',
      guards: [RoleGuard(['admin'])],
    ),

    // Страница моих заявок (для тренеров)
    AutoRoute(
      page: MyApplicationsRoute.page,
      path: '/my-applications',
      guards: [RoleGuard(['coach'])],
    ),

    // Страница назначения судей (только для админов)
    AutoRoute(
      page: JudgingManagementRoute.page,
      path: '/judging',
      guards: [RoleGuard(['admin'])],
    ),

    // Страница статистики судейства (для всех аутентифицированных пользователей)
    AutoRoute(
      page: JudgesStatisticsRoute.page,
      path: '/judges-statistics',
      guards: [AuthGuard()],
    ),

    // Страница управления тренерами
    AutoRoute(
      page: CoachesRoute.page,
      path: '/coaches',
      guards: [AuthGuard()],
    ),

    // Страница управления судьями
    AutoRoute(
      page: JudgesRoute.page,
      path: '/judges',
      guards: [AuthGuard()],
    ),

    // Страница управления игроками
    AutoRoute(
      page: PlayersRoute.page,
      path: '/players',
      guards: [AuthGuard()],
    ),

    // Страница управления пользователями (только для администраторов)
    AutoRoute(
      page: UsersManagementRoute.page,
      path: '/users-management',
      guards: [RoleGuard(['admin'])],
    ),

    // Страница генерации PDF отчетов (только для администраторов)
    AutoRoute(
      page: ReportsRoute.page,
      path: '/reports',
      guards: [RoleGuard(['admin'])],
    ),

    // Страница уведомлений (для всех аутентифицированных пользователей)
    AutoRoute(
      page: NotificationsRoute.page,
      path: '/notifications',
      guards: [AuthGuard()],
    ),
  ];
}


