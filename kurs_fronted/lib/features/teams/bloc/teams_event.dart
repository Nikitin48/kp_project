part of 'teams_bloc.dart';

abstract class TeamsEvent extends Equatable {
  const TeamsEvent();

  @override
  List<Object?> get props => [];
}

class LoadTeams extends TeamsEvent {
  final int? page;
  final int? pageSize;

  const LoadTeams({this.page, this.pageSize});

  @override
  List<Object?> get props => [page, pageSize];
}

class SearchTeams extends TeamsEvent {
  final String query;

  const SearchTeams(this.query);

  @override
  List<Object?> get props => [query];
}

class SearchTeamsAdvanced extends TeamsEvent {
  final String? query;
  final String? city;
  final String? sort;
  final String? order;
  final int? page;
  final int? pageSize;

  const SearchTeamsAdvanced({
    this.query,
    this.city,
    this.sort,
    this.order,
    this.page,
    this.pageSize,
  });

  @override
  List<Object?> get props => [query, city, sort, order, page, pageSize];
}

class SearchTeamsByPlayer extends TeamsEvent {
  final String playerName;

  const SearchTeamsByPlayer(this.playerName);

  @override
  List<Object?> get props => [playerName];
}

class SearchTeamsByCoach extends TeamsEvent {
  final String coachName;

  const SearchTeamsByCoach(this.coachName);

  @override
  List<Object?> get props => [coachName];
}

class AdvancedSearchTeams extends TeamsEvent {
  final String? query;
  final String? city;
  final bool? hasPlayers;
  final bool? hasCoaches;
  final int? minPlayers;
  final int? maxPlayers;

  const AdvancedSearchTeams({
    this.query,
    this.city,
    this.hasPlayers,
    this.hasCoaches,
    this.minPlayers,
    this.maxPlayers,
  });

  @override
  List<Object?> get props => [query, city, hasPlayers, hasCoaches, minPlayers, maxPlayers];
}

class CreateTeam extends TeamsEvent {
  final Team team;

  const CreateTeam(this.team);

  @override
  List<Object?> get props => [team];
}

class UpdateTeam extends TeamsEvent {
  final int id;
  final Team team;

  const UpdateTeam(this.id, this.team);

  @override
  List<Object?> get props => [id, team];
}

class DeleteTeam extends TeamsEvent {
  final int id;

  const DeleteTeam(this.id);

  @override
  List<Object?> get props => [id];
}
