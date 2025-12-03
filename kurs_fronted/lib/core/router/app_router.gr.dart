// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

part of 'app_router.dart';

/// generated route for
/// [ApplicationsPage]
class ApplicationsRoute extends PageRouteInfo<void> {
  const ApplicationsRoute({List<PageRouteInfo>? children})
    : super(ApplicationsRoute.name, initialChildren: children);

  static const String name = 'ApplicationsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const ApplicationsPage();
    },
  );
}

/// generated route for
/// [CoachesPage]
class CoachesRoute extends PageRouteInfo<void> {
  const CoachesRoute({List<PageRouteInfo>? children})
    : super(CoachesRoute.name, initialChildren: children);

  static const String name = 'CoachesRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const CoachesPage();
    },
  );
}

/// generated route for
/// [CompetitionDetailsPage]
class CompetitionDetailsRoute
    extends PageRouteInfo<CompetitionDetailsRouteArgs> {
  CompetitionDetailsRoute({
    Key? key,
    required String competitionId,
    List<PageRouteInfo>? children,
  }) : super(
         CompetitionDetailsRoute.name,
         args: CompetitionDetailsRouteArgs(
           key: key,
           competitionId: competitionId,
         ),
         rawPathParams: {'competitionId': competitionId},
         initialChildren: children,
       );

  static const String name = 'CompetitionDetailsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<CompetitionDetailsRouteArgs>(
        orElse: () => CompetitionDetailsRouteArgs(
          competitionId: pathParams.getString('competitionId'),
        ),
      );
      return CompetitionDetailsPage(
        key: args.key,
        competitionId: args.competitionId,
      );
    },
  );
}

class CompetitionDetailsRouteArgs {
  const CompetitionDetailsRouteArgs({this.key, required this.competitionId});

  final Key? key;

  final String competitionId;

  @override
  String toString() {
    return 'CompetitionDetailsRouteArgs{key: $key, competitionId: $competitionId}';
  }
}

/// generated route for
/// [CompetitionsPage]
class CompetitionsRoute extends PageRouteInfo<void> {
  const CompetitionsRoute({List<PageRouteInfo>? children})
    : super(CompetitionsRoute.name, initialChildren: children);

  static const String name = 'CompetitionsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const CompetitionsPage();
    },
  );
}

/// generated route for
/// [HomePage]
class HomeRoute extends PageRouteInfo<void> {
  const HomeRoute({List<PageRouteInfo>? children})
    : super(HomeRoute.name, initialChildren: children);

  static const String name = 'HomeRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const HomePage();
    },
  );
}

/// generated route for
/// [JudgesPage]
class JudgesRoute extends PageRouteInfo<void> {
  const JudgesRoute({List<PageRouteInfo>? children})
    : super(JudgesRoute.name, initialChildren: children);

  static const String name = 'JudgesRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const JudgesPage();
    },
  );
}

/// generated route for
/// [JudgesStatisticsPage]
class JudgesStatisticsRoute extends PageRouteInfo<void> {
  const JudgesStatisticsRoute({List<PageRouteInfo>? children})
    : super(JudgesStatisticsRoute.name, initialChildren: children);

  static const String name = 'JudgesStatisticsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const JudgesStatisticsPage();
    },
  );
}

/// generated route for
/// [JudgingManagementPage]
class JudgingManagementRoute extends PageRouteInfo<void> {
  const JudgingManagementRoute({List<PageRouteInfo>? children})
    : super(JudgingManagementRoute.name, initialChildren: children);

  static const String name = 'JudgingManagementRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const JudgingManagementPage();
    },
  );
}

/// generated route for
/// [LoginPage]
class LoginRoute extends PageRouteInfo<void> {
  const LoginRoute({List<PageRouteInfo>? children})
    : super(LoginRoute.name, initialChildren: children);

  static const String name = 'LoginRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const LoginPage();
    },
  );
}

/// generated route for
/// [MyApplicationsPage]
class MyApplicationsRoute extends PageRouteInfo<void> {
  const MyApplicationsRoute({List<PageRouteInfo>? children})
    : super(MyApplicationsRoute.name, initialChildren: children);

  static const String name = 'MyApplicationsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const MyApplicationsPage();
    },
  );
}

/// generated route for
/// [NotificationsPage]
class NotificationsRoute extends PageRouteInfo<void> {
  const NotificationsRoute({List<PageRouteInfo>? children})
    : super(NotificationsRoute.name, initialChildren: children);

  static const String name = 'NotificationsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const NotificationsPage();
    },
  );
}

/// generated route for
/// [PlayersPage]
class PlayersRoute extends PageRouteInfo<void> {
  const PlayersRoute({List<PageRouteInfo>? children})
    : super(PlayersRoute.name, initialChildren: children);

  static const String name = 'PlayersRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const PlayersPage();
    },
  );
}

/// generated route for
/// [ProfilePage]
class ProfileRoute extends PageRouteInfo<void> {
  const ProfileRoute({List<PageRouteInfo>? children})
    : super(ProfileRoute.name, initialChildren: children);

  static const String name = 'ProfileRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const ProfilePage();
    },
  );
}

/// generated route for
/// [RegisterPage]
class RegisterRoute extends PageRouteInfo<void> {
  const RegisterRoute({List<PageRouteInfo>? children})
    : super(RegisterRoute.name, initialChildren: children);

  static const String name = 'RegisterRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const RegisterPage();
    },
  );
}

/// generated route for
/// [ReportsPage]
class ReportsRoute extends PageRouteInfo<void> {
  const ReportsRoute({List<PageRouteInfo>? children})
    : super(ReportsRoute.name, initialChildren: children);

  static const String name = 'ReportsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const ReportsPage();
    },
  );
}

/// generated route for
/// [TeamDetailsPage]
class TeamDetailsRoute extends PageRouteInfo<TeamDetailsRouteArgs> {
  TeamDetailsRoute({
    Key? key,
    required String teamId,
    List<PageRouteInfo>? children,
  }) : super(
         TeamDetailsRoute.name,
         args: TeamDetailsRouteArgs(key: key, teamId: teamId),
         initialChildren: children,
       );

  static const String name = 'TeamDetailsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TeamDetailsRouteArgs>();
      return TeamDetailsPage(key: args.key, teamId: args.teamId);
    },
  );
}

class TeamDetailsRouteArgs {
  const TeamDetailsRouteArgs({this.key, required this.teamId});

  final Key? key;

  final String teamId;

  @override
  String toString() {
    return 'TeamDetailsRouteArgs{key: $key, teamId: $teamId}';
  }
}

/// generated route for
/// [TeamsPage]
class TeamsRoute extends PageRouteInfo<void> {
  const TeamsRoute({List<PageRouteInfo>? children})
    : super(TeamsRoute.name, initialChildren: children);

  static const String name = 'TeamsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const TeamsPage();
    },
  );
}

/// generated route for
/// [UsersManagementPage]
class UsersManagementRoute extends PageRouteInfo<void> {
  const UsersManagementRoute({List<PageRouteInfo>? children})
    : super(UsersManagementRoute.name, initialChildren: children);

  static const String name = 'UsersManagementRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const UsersManagementPage();
    },
  );
}
