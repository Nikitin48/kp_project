import 'package:basketmanager/core/models/team.dart';
import 'package:equatable/equatable.dart';

/// Статистика команды в группе
class TeamGroupStats extends Equatable {
  final Team team;
  final int points; // Очки (1 победа = 1 очко)
  final int wins; // Количество побед
  final int losses; // Количество поражений
  final int draws; // Количество ничьих (если поддерживается)
  final int gamesPlayed; // Сыгранных игр
  final int goalsFor; // Забито голов/очков
  final int goalsAgainst; // Пропущено голов/очков
  final int goalDifference; // Разница голов/очков (goalsFor - goalsAgainst)

  const TeamGroupStats({
    required this.team,
    this.points = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.gamesPlayed = 0,
    this.goalsFor = 0,
    this.goalsAgainst = 0,
    this.goalDifference = 0,
  });

  TeamGroupStats copyWith({
    Team? team,
    int? points,
    int? wins,
    int? losses,
    int? draws,
    int? gamesPlayed,
    int? goalsFor,
    int? goalsAgainst,
    int? goalDifference,
  }) {
    return TeamGroupStats(
      team: team ?? this.team,
      points: points ?? this.points,
      wins: wins ?? this.wins,
      losses: losses ?? this.losses,
      draws: draws ?? this.draws,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      goalsFor: goalsFor ?? this.goalsFor,
      goalsAgainst: goalsAgainst ?? this.goalsAgainst,
      goalDifference: goalDifference ?? this.goalDifference,
    );
  }

  @override
  List<Object?> get props => [
        team,
        points,
        wins,
        losses,
        draws,
        gamesPlayed,
        goalsFor,
        goalsAgainst,
        goalDifference,
      ];
}

