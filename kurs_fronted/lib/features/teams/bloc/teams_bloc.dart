import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/team.dart';
import 'package:basketmanager/core/services/team_service.dart';

part 'teams_event.dart';
part 'teams_state.dart';

@injectable
class TeamsBloc extends Bloc<TeamsEvent, TeamsState> {
  final TeamService _teamService;

  TeamsBloc(this._teamService) : super(TeamsInitial()) {
    on<LoadTeams>(_onLoadTeams);
    on<SearchTeams>(_onSearchTeams);
    on<SearchTeamsAdvanced>(_onSearchTeamsAdvanced);
    on<SearchTeamsByPlayer>(_onSearchTeamsByPlayer);
    on<SearchTeamsByCoach>(_onSearchTeamsByCoach);
    on<AdvancedSearchTeams>(_onAdvancedSearchTeams);
    on<CreateTeam>(_onCreateTeam);
    on<UpdateTeam>(_onUpdateTeam);
    on<DeleteTeam>(_onDeleteTeam);
  }

  Future<void> _onLoadTeams(LoadTeams event, Emitter<TeamsState> emit) async {
    try {
      emit(TeamsLoading());
      final teams = await _teamService.getTeams(
        page: event.page,
        pageSize: event.pageSize,
      );
      emit(TeamsLoaded(teams: teams));
    } catch (e, stackTrace) {
      debugPrint('Error loading teams: $e');
      debugPrint('Stack trace: $stackTrace');
      emit(TeamsError(message: e.toString()));
    }
  }

  Future<void> _onSearchTeams(SearchTeams event, Emitter<TeamsState> emit) async {
    try {
      emit(TeamsLoading());
      final teams = await _teamService.searchTeams(event.query);
      emit(TeamsLoaded(teams: teams));
    } catch (e) {
      emit(TeamsError(message: e.toString()));
    }
  }

  Future<void> _onSearchTeamsAdvanced(SearchTeamsAdvanced event, Emitter<TeamsState> emit) async {
    try {
      emit(TeamsLoading());
      final result = await _teamService.searchTeamsAdvanced(
        query: event.query,
        city: event.city,
        sort: event.sort,
        order: event.order,
        page: event.page,
        pageSize: event.pageSize,
      );
      
      emit(TeamsLoaded(
        teams: result['teams'] as List<Team>,
        totalCount: result['count'] as int?,
        currentPage: result['page'] as int?,
        totalPages: result['total_pages'] as int?,
        hasNext: result['has_next'] as bool?,
        hasPrevious: result['has_previous'] as bool?,
      ));
    } catch (e) {
      emit(TeamsError(message: e.toString()));
    }
  }

  Future<void> _onSearchTeamsByPlayer(SearchTeamsByPlayer event, Emitter<TeamsState> emit) async {
    try {
      emit(TeamsLoading());
      final teams = await _teamService.searchTeamsByPlayer(event.playerName);
      emit(TeamsLoaded(teams: teams));
    } catch (e) {
      emit(TeamsError(message: e.toString()));
    }
  }

  Future<void> _onSearchTeamsByCoach(SearchTeamsByCoach event, Emitter<TeamsState> emit) async {
    try {
      emit(TeamsLoading());
      final teams = await _teamService.searchTeamsByCoach(event.coachName);
      emit(TeamsLoaded(teams: teams));
    } catch (e) {
      emit(TeamsError(message: e.toString()));
    }
  }

  Future<void> _onAdvancedSearchTeams(AdvancedSearchTeams event, Emitter<TeamsState> emit) async {
    try {
      emit(TeamsLoading());
      final teams = await _teamService.advancedSearchTeams(
        query: event.query,
        city: event.city,
        hasPlayers: event.hasPlayers,
        hasCoaches: event.hasCoaches,
        minPlayers: event.minPlayers,
        maxPlayers: event.maxPlayers,
      );
      emit(TeamsLoaded(teams: teams));
    } catch (e) {
      emit(TeamsError(message: e.toString()));
    }
  }

  Future<void> _onCreateTeam(CreateTeam event, Emitter<TeamsState> emit) async {
    try {
      emit(TeamsLoading());
      await _teamService.createTeam(event.team);
      final teams = await _teamService.getTeams();
      emit(TeamsLoaded(teams: teams));
    } catch (e) {
      emit(TeamsError(message: e.toString()));
    }
  }

  Future<void> _onUpdateTeam(UpdateTeam event, Emitter<TeamsState> emit) async {
    try {
      emit(TeamsLoading());
      await _teamService.updateTeam(event.id, event.team);
      final teams = await _teamService.getTeams();
      emit(TeamsLoaded(teams: teams));
    } catch (e) {
      emit(TeamsError(message: e.toString()));
    }
  }

  Future<void> _onDeleteTeam(DeleteTeam event, Emitter<TeamsState> emit) async {
    try {
      emit(TeamsLoading());
      await _teamService.deleteTeam(event.id);
      final teams = await _teamService.getTeams();
      emit(TeamsLoaded(teams: teams));
    } catch (e, stackTrace) {
      debugPrint('Error deleting team: $e');
      debugPrint('Stack trace: $stackTrace');
      emit(TeamsError(message: e.toString()));
    }
  }
}
