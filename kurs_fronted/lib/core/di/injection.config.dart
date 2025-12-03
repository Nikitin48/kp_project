// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:basketmanager/core/auth/auth_bloc.dart' as _i227;
import 'package:basketmanager/core/services/api_service.dart' as _i296;
import 'package:basketmanager/core/services/application_service.dart' as _i1025;
import 'package:basketmanager/core/services/auth_service.dart' as _i192;
import 'package:basketmanager/core/services/coach_service.dart' as _i59;
import 'package:basketmanager/core/services/competition_service.dart' as _i432;
import 'package:basketmanager/core/services/game_service.dart' as _i502;
import 'package:basketmanager/core/services/judge_service.dart' as _i393;
import 'package:basketmanager/core/services/judging_service.dart' as _i630;
import 'package:basketmanager/core/services/notification_service.dart' as _i624;
import 'package:basketmanager/core/services/pdf_report_service.dart' as _i620;
import 'package:basketmanager/core/services/permission_service.dart' as _i975;
import 'package:basketmanager/core/services/player_service.dart' as _i121;
import 'package:basketmanager/core/services/stage_service.dart' as _i369;
import 'package:basketmanager/core/services/statistics_service.dart' as _i38;
import 'package:basketmanager/core/services/storage_service.dart' as _i602;
import 'package:basketmanager/core/services/team_service.dart' as _i354;
import 'package:basketmanager/core/services/tournament_generator_service.dart'
    as _i103;
import 'package:basketmanager/features/competitions/bloc/competitions_bloc.dart'
    as _i523;
import 'package:basketmanager/features/teams/bloc/teams_bloc.dart' as _i1052;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    gh.factory<_i620.PdfReportService>(() => _i620.PdfReportService());
    gh.singleton<_i975.PermissionService>(() => _i975.PermissionService());
    gh.singleton<_i602.StorageService>(() => _i602.StorageService());
    gh.singleton<_i296.ApiService>(
      () => _i296.ApiService(gh<_i602.StorageService>()),
    );
    gh.singleton<_i192.AuthService>(
      () =>
          _i192.AuthService(gh<_i296.ApiService>(), gh<_i602.StorageService>()),
    );
    gh.singleton<_i59.CoachService>(
      () => _i59.CoachService(gh<_i296.ApiService>()),
    );
    gh.singleton<_i432.CompetitionService>(
      () => _i432.CompetitionService(gh<_i296.ApiService>()),
    );
    gh.singleton<_i502.GameService>(
      () => _i502.GameService(gh<_i296.ApiService>()),
    );
    gh.singleton<_i354.TeamService>(
      () => _i354.TeamService(gh<_i296.ApiService>()),
    );
    gh.singleton<_i369.StageService>(
      () => _i369.StageService(gh<_i296.ApiService>()),
    );
    gh.singleton<_i630.JudgingService>(
      () => _i630.JudgingService(gh<_i296.ApiService>()),
    );
    gh.singleton<_i393.JudgeService>(
      () => _i393.JudgeService(gh<_i296.ApiService>()),
    );
    gh.singleton<_i624.NotificationService>(
      () => _i624.NotificationService(gh<_i296.ApiService>()),
    );
    gh.singleton<_i121.PlayerService>(
      () => _i121.PlayerService(gh<_i296.ApiService>()),
    );
    gh.singleton<_i38.StatisticsService>(
      () => _i38.StatisticsService(gh<_i296.ApiService>()),
    );
    gh.singleton<_i1025.ApplicationService>(
      () => _i1025.ApplicationService(
        gh<_i296.ApiService>(),
        gh<_i624.NotificationService>(),
        gh<_i432.CompetitionService>(),
        gh<_i59.CoachService>(),
      ),
    );
    gh.factory<_i1052.TeamsBloc>(
      () => _i1052.TeamsBloc(gh<_i354.TeamService>()),
    );
    gh.singleton<_i227.AuthBloc>(() => _i227.AuthBloc(gh<_i192.AuthService>()));
    gh.factory<_i103.TournamentGeneratorService>(
      () => _i103.TournamentGeneratorService(
        gh<_i502.GameService>(),
        gh<_i369.StageService>(),
      ),
    );
    gh.factory<_i523.CompetitionsBloc>(
      () => _i523.CompetitionsBloc(gh<_i432.CompetitionService>()),
    );
    return this;
  }
}
