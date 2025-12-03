import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/utils/json_parser.dart';

/// Модель назначения судьи на игру
/// Соответствует API endpoints из документации
class Judging extends Equatable {
  final int judgeId;
  final int gameId;
  final String? judgeFullName;
  final DateTime? gameDateTimeEvent;
  final String? gamePlaceEvent;
  final bool? gameStatus;
  final int? judgeExperience;
  final String? judgeNumberPhone;
  
  // Дополнительные поля с информацией об игре
  final String? homeTeamName;
  final String? awayTeamName;
  final String? stageName;
  final String? competitionName;

  const Judging({
    required this.judgeId,
    required this.gameId,
    this.judgeFullName,
    this.gameDateTimeEvent,
    this.gamePlaceEvent,
    this.gameStatus,
    this.judgeExperience,
    this.judgeNumberPhone,
    this.homeTeamName,
    this.awayTeamName,
    this.stageName,
    this.competitionName,
  });

  factory Judging.fromJson(Map<String, dynamic> json) {
    return Judging(
      judgeId: JsonParser.parseInt(json['judge_id']),
      gameId: JsonParser.parseInt(json['game_id']),
      judgeFullName: JsonParser.parseNullableString(json['judge_full_name']),
      gameDateTimeEvent: JsonParser.parseNullableDateTime(json['game_date_time_event']),
      gamePlaceEvent: JsonParser.parseNullableString(json['game_place_event']),
      gameStatus: JsonParser.parseNullableBool(json['game_status']),
      judgeExperience: JsonParser.parseInt(json['judge_experience']),
      judgeNumberPhone: JsonParser.parseNullableString(json['judge_number_phone']),
      // Новые поля
      homeTeamName: JsonParser.parseNullableString(json['home_team_name'] ?? json['team_one_name']),
      awayTeamName: JsonParser.parseNullableString(json['away_team_name'] ?? json['team_two_name']),
      stageName: JsonParser.parseNullableString(json['stage_name']),
      competitionName: JsonParser.parseNullableString(json['competition_name']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'judge_id': judgeId,
      'game_id': gameId,
      if (judgeFullName != null) 'judge_full_name': judgeFullName,
      if (gameDateTimeEvent != null) 'game_date_time_event': gameDateTimeEvent!.toIso8601String(),
      if (gamePlaceEvent != null) 'game_place_event': gamePlaceEvent,
      if (gameStatus != null) 'game_status': gameStatus,
      if (judgeExperience != null) 'judge_experience': judgeExperience,
      if (judgeNumberPhone != null) 'judge_number_phone': judgeNumberPhone,
      if (homeTeamName != null) 'home_team_name': homeTeamName,
      if (awayTeamName != null) 'away_team_name': awayTeamName,
      if (stageName != null) 'stage_name': stageName,
      if (competitionName != null) 'competition_name': competitionName,
    };
  }

  Judging copyWith({
    int? judgeId,
    int? gameId,
    String? judgeFullName,
    DateTime? gameDateTimeEvent,
    String? gamePlaceEvent,
    bool? gameStatus,
    int? judgeExperience,
    String? judgeNumberPhone,
    String? homeTeamName,
    String? awayTeamName,
    String? stageName,
    String? competitionName,
  }) {
    return Judging(
      judgeId: judgeId ?? this.judgeId,
      gameId: gameId ?? this.gameId,
      judgeFullName: judgeFullName ?? this.judgeFullName,
      gameDateTimeEvent: gameDateTimeEvent ?? this.gameDateTimeEvent,
      gamePlaceEvent: gamePlaceEvent ?? this.gamePlaceEvent,
      gameStatus: gameStatus ?? this.gameStatus,
      judgeExperience: judgeExperience ?? this.judgeExperience,
      judgeNumberPhone: judgeNumberPhone ?? this.judgeNumberPhone,
      homeTeamName: homeTeamName ?? this.homeTeamName,
      awayTeamName: awayTeamName ?? this.awayTeamName,
      stageName: stageName ?? this.stageName,
      competitionName: competitionName ?? this.competitionName,
    );
  }

  @override
  List<Object?> get props => [
        judgeId,
        gameId,
        judgeFullName,
        gameDateTimeEvent,
        gamePlaceEvent,
        gameStatus,
        judgeExperience,
        judgeNumberPhone,
        homeTeamName,
        awayTeamName,
        stageName,
        competitionName,
      ];
}