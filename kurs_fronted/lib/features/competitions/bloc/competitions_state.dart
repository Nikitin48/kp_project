import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/models/competition.dart';

abstract class CompetitionsState extends Equatable {
  const CompetitionsState();

  @override
  List<Object?> get props => [];
}

class CompetitionsInitial extends CompetitionsState {
  const CompetitionsInitial();
}

class CompetitionsLoading extends CompetitionsState {
  const CompetitionsLoading();
}

class CompetitionsLoaded extends CompetitionsState {
  final List<Competition> competitions;
  final int? totalCount;
  final int? totalPages;
  final int? currentPage;
  final bool? hasNext;
  final bool? hasPrevious;

  const CompetitionsLoaded({
    required this.competitions,
    this.totalCount,
    this.totalPages,
    this.currentPage,
    this.hasNext,
    this.hasPrevious,
  });

  @override
  List<Object?> get props => [
        competitions,
        totalCount,
        totalPages,
        currentPage,
        hasNext,
        hasPrevious,
      ];
}

class CompetitionsError extends CompetitionsState {
  final String message;

  const CompetitionsError(this.message);

  @override
  List<Object?> get props => [message];
}

class CompetitionCreated extends CompetitionsState {
  final Competition competition;

  const CompetitionCreated(this.competition);

  @override
  List<Object?> get props => [competition];
}

class CompetitionUpdated extends CompetitionsState {
  final Competition competition;

  const CompetitionUpdated(this.competition);

  @override
  List<Object?> get props => [competition];
}

class CompetitionDeleted extends CompetitionsState {
  final int competitionId;

  const CompetitionDeleted(this.competitionId);

  @override
  List<Object?> get props => [competitionId];
}
