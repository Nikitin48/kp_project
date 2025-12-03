part of 'teams_bloc.dart';

abstract class TeamsState extends Equatable {
  const TeamsState();

  @override
  List<Object?> get props => [];
}

class TeamsInitial extends TeamsState {}

class TeamsLoading extends TeamsState {}

class TeamsLoaded extends TeamsState {
  final List<Team> teams;
  final int? totalCount;
  final int? currentPage;
  final int? totalPages;
  final bool? hasNext;
  final bool? hasPrevious;

  const TeamsLoaded({
    required this.teams,
    this.totalCount,
    this.currentPage,
    this.totalPages,
    this.hasNext,
    this.hasPrevious,
  });

  @override
  List<Object?> get props => [teams, totalCount, currentPage, totalPages, hasNext, hasPrevious];
}

class TeamsError extends TeamsState {
  final String message;

  const TeamsError({required this.message});

  @override
  List<Object?> get props => [message];
}
