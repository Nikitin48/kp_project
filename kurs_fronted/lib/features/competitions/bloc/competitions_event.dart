import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/models/competition.dart';

abstract class CompetitionsEvent extends Equatable {
  const CompetitionsEvent();

  @override
  List<Object?> get props => [];
}

class LoadCompetitions extends CompetitionsEvent {
  const LoadCompetitions();
}

class SearchCompetitions extends CompetitionsEvent {
  final String query;

  const SearchCompetitions(this.query);

  @override
  List<Object?> get props => [query];
}

class SearchCompetitionsAdvanced extends CompetitionsEvent {
  final String? query;
  final String? place;
  final String? status;
  final String sort;
  final String order;
  final int page;
  final int pageSize;

  const SearchCompetitionsAdvanced({
    this.query,
    this.place,
    this.status,
    this.sort = 'competition_name',
    this.order = 'asc',
    this.page = 1,
    this.pageSize = 20,
  });

  @override
  List<Object?> get props => [query, place, status, sort, order, page, pageSize];
}

class LoadActiveCompetitions extends CompetitionsEvent {
  const LoadActiveCompetitions();
}

class LoadUpcomingCompetitions extends CompetitionsEvent {
  const LoadUpcomingCompetitions();
}

class LoadFinishedCompetitions extends CompetitionsEvent {
  const LoadFinishedCompetitions();
}

class CreateCompetition extends CompetitionsEvent {
  final Competition competition;

  const CreateCompetition(this.competition);

  @override
  List<Object?> get props => [competition];
}

class UpdateCompetition extends CompetitionsEvent {
  final int id;
  final Competition competition;

  const UpdateCompetition(this.id, this.competition);

  @override
  List<Object?> get props => [id, competition];
}

class DeleteCompetition extends CompetitionsEvent {
  final int id;

  const DeleteCompetition(this.id);

  @override
  List<Object?> get props => [id];
}
