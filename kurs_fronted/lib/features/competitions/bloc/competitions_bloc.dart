import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/services/competition_service.dart';
import 'package:basketmanager/features/competitions/bloc/competitions_event.dart';
import 'package:basketmanager/features/competitions/bloc/competitions_state.dart';

@injectable
class CompetitionsBloc extends Bloc<CompetitionsEvent, CompetitionsState> {
  final CompetitionService _competitionService;

  CompetitionsBloc(this._competitionService) : super(const CompetitionsInitial()) {
    on<LoadCompetitions>(_onLoadCompetitions);
    on<SearchCompetitions>(_onSearchCompetitions);
    on<SearchCompetitionsAdvanced>(_onSearchCompetitionsAdvanced);
    on<LoadActiveCompetitions>(_onLoadActiveCompetitions);
    on<LoadUpcomingCompetitions>(_onLoadUpcomingCompetitions);
    on<LoadFinishedCompetitions>(_onLoadFinishedCompetitions);
    on<CreateCompetition>(_onCreateCompetition);
    on<UpdateCompetition>(_onUpdateCompetition);
    on<DeleteCompetition>(_onDeleteCompetition);
  }

  Future<void> _onLoadCompetitions(
    LoadCompetitions event,
    Emitter<CompetitionsState> emit,
  ) async {
    try {
      emit(const CompetitionsLoading());
      final competitions = await _competitionService.getCompetitions();
      emit(CompetitionsLoaded(competitions: competitions));
    } catch (e) {
      emit(CompetitionsError(e.toString()));
    }
  }

  Future<void> _onSearchCompetitions(
    SearchCompetitions event,
    Emitter<CompetitionsState> emit,
  ) async {
    try {
      emit(const CompetitionsLoading());
      final competitions = await _competitionService.getCompetitions(search: event.query);
      emit(CompetitionsLoaded(competitions: competitions));
    } catch (e) {
      emit(CompetitionsError(e.toString()));
    }
  }

  Future<void> _onSearchCompetitionsAdvanced(
    SearchCompetitionsAdvanced event,
    Emitter<CompetitionsState> emit,
  ) async {
    try {
      emit(const CompetitionsLoading());
      final competitions = await _competitionService.getCompetitions(
        page: event.page,
        pageSize: event.pageSize,
        search: event.query,
      );
      emit(CompetitionsLoaded(
        competitions: competitions,
        currentPage: event.page,
        totalPages: competitions.length >= event.pageSize ? event.page + 1 : event.page,
        hasNext: competitions.length >= event.pageSize,
        hasPrevious: event.page > 1,
      ));
    } catch (e) {
      emit(CompetitionsError(e.toString()));
    }
  }

  Future<void> _onLoadActiveCompetitions(
    LoadActiveCompetitions event,
    Emitter<CompetitionsState> emit,
  ) async {
    try {
      emit(const CompetitionsLoading());
      final competitions = await _competitionService.getActiveCompetitions();
      emit(CompetitionsLoaded(competitions: competitions));
    } catch (e) {
      emit(CompetitionsError(e.toString()));
    }
  }

  Future<void> _onLoadUpcomingCompetitions(
    LoadUpcomingCompetitions event,
    Emitter<CompetitionsState> emit,
  ) async {
    try {
      emit(const CompetitionsLoading());
      final competitions = await _competitionService.getUpcomingCompetitions();
      emit(CompetitionsLoaded(competitions: competitions));
    } catch (e) {
      emit(CompetitionsError(e.toString()));
    }
  }

  Future<void> _onLoadFinishedCompetitions(
    LoadFinishedCompetitions event,
    Emitter<CompetitionsState> emit,
  ) async {
    try {
      emit(const CompetitionsLoading());
      final competitions = await _competitionService.getFinishedCompetitions();
      emit(CompetitionsLoaded(competitions: competitions));
    } catch (e) {
      emit(CompetitionsError(e.toString()));
    }
  }

  Future<void> _onCreateCompetition(
    CreateCompetition event,
    Emitter<CompetitionsState> emit,
  ) async {
    try {
      final competition = await _competitionService.createCompetition(event.competition);
      emit(CompetitionCreated(competition));
      // Перезагружаем список соревнований
      add(const LoadCompetitions());
    } catch (e) {
      emit(CompetitionsError(e.toString()));
    }
  }

  Future<void> _onUpdateCompetition(
    UpdateCompetition event,
    Emitter<CompetitionsState> emit,
  ) async {
    try {
      final competition = await _competitionService.updateCompetition(event.id, event.competition);
      emit(CompetitionUpdated(competition));
      // Перезагружаем список соревнований
      add(const LoadCompetitions());
    } catch (e) {
      emit(CompetitionsError(e.toString()));
    }
  }

  Future<void> _onDeleteCompetition(
    DeleteCompetition event,
    Emitter<CompetitionsState> emit,
  ) async {
    try {
      await _competitionService.deleteCompetition(event.id);
      emit(CompetitionDeleted(event.id));
      // Перезагружаем список соревнований
      add(const LoadCompetitions());
    } catch (e) {
      emit(CompetitionsError(e.toString()));
    }
  }
}
