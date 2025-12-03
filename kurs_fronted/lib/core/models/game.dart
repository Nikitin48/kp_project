import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/utils/json_parser.dart';

class Game extends Equatable {
  final int id;
  final int? stageId;
  final int? competitionId;
  final DateTime? gameDate;
  final String? gameLocation;
  final String? gameStatus;
  final int? homeTeamScore;
  final int? awayTeamScore;
  final int? homeTeamId;
  final int? awayTeamId;
  final String? homeTeamName;
  final String? awayTeamName;
  final String? stageName;
  final String? competitionName; // Название соревнования (может приходить из API)
  final int? gameWinnerId;

  const Game({
    required this.id,
    this.stageId,
    this.competitionId,
    this.gameDate,
    this.gameLocation,
    this.gameStatus,
    this.homeTeamScore,
    this.awayTeamScore,
    this.homeTeamId,
    this.awayTeamId,
    this.homeTeamName,
    this.awayTeamName,
    this.stageName,
    this.competitionName,
    this.gameWinnerId,
  });

  factory Game.fromJson(Map<String, dynamic> json) {
    // Парсим game_status - может быть bool или String
    String? gameStatus;
    if (json['game_status'] is bool) {
      gameStatus = json['game_status'] == true ? 'Завершена' : 'Запланирована';
    } else if (json['game_status'] is String) {
      gameStatus = json['game_status'];
    }
    
    return Game(
      id: JsonParser.parseInt(json['game_id'] ?? json['id']),
      stageId: JsonParser.parseInt(json['stage']),
      competitionId: JsonParser.parseNullableInt(json['competition_id'] ?? json['competition']),
      gameDate: json['game_date_time_event'] != null 
        ? JsonParser.parseDateTime(json['game_date_time_event'])
        : JsonParser.parseDateTime(json['game_date']),
      gameLocation: JsonParser.parseNullableString(json['game_place_event'] ?? json['game_location']),
      gameStatus: gameStatus,
      homeTeamScore: JsonParser.parseInt(json['home_team_score']),
      awayTeamScore: JsonParser.parseInt(json['away_team_score']),
      homeTeamId: JsonParser.parseNullableInt(json['team_one'] ?? json['home_team']),
      awayTeamId: JsonParser.parseNullableInt(json['team_two'] ?? json['away_team']),
      homeTeamName: JsonParser.parseNullableString(json['team_one_name'] ?? json['home_team_name']),
      awayTeamName: JsonParser.parseNullableString(json['team_two_name'] ?? json['away_team_name']),
      stageName: JsonParser.parseNullableString(json['stage_name']),
      competitionName: JsonParser.parseNullableString(json['competition_name']),
      gameWinnerId: JsonParser.parseNullableInt(json['game_winner']),
    );
  }

  Map<String, dynamic> toJson() {
    // Конвертируем статус из строки в boolean для API
    bool? statusBool;
    if (gameStatus != null) {
      statusBool = gameStatus == 'Завершена' || gameStatus == 'В процессе' || gameStatus == 'true';
    }
    
    return {
      if (id != 0) 'game_id': id,  // Не отправляем id при создании (id == 0)
      'stage': stageId,
      if (competitionId != null) 'competition_id': competitionId,
      'team_one': homeTeamId,
      'team_two': awayTeamId,
      // Формат даты: только YYYY-MM-DD (без времени)
      if (gameDate != null) 'game_date_time_event': 
        '${gameDate!.year.toString().padLeft(4, '0')}-${gameDate!.month.toString().padLeft(2, '0')}-${gameDate!.day.toString().padLeft(2, '0')}',
      // game_place_event - обязательное поле
      'game_place_event': gameLocation ?? 'Место проведения не указано',
      // game_status должен быть boolean
      'game_status': statusBool ?? false,
      if (homeTeamScore != null) 'home_team_score': homeTeamScore,
      if (awayTeamScore != null) 'away_team_score': awayTeamScore,
      if (gameWinnerId != null) 'game_winner': gameWinnerId,
      // Не отправляем вычисляемые поля: home_team_name, away_team_name, stage_name
    };
  }

  Game copyWith({
    int? id,
    int? stageId,
    int? competitionId,
    DateTime? gameDate,
    String? gameLocation,
    String? gameStatus,
    int? homeTeamScore,
    int? awayTeamScore,
    int? homeTeamId,
    int? awayTeamId,
    String? homeTeamName,
    String? awayTeamName,
    String? stageName,
    String? competitionName,
    int? gameWinnerId,
  }) {
    return Game(
      id: id ?? this.id,
      stageId: stageId ?? this.stageId,
      competitionId: competitionId ?? this.competitionId,
      gameDate: gameDate ?? this.gameDate,
      gameLocation: gameLocation ?? this.gameLocation,
      gameStatus: gameStatus ?? this.gameStatus,
      homeTeamScore: homeTeamScore ?? this.homeTeamScore,
      awayTeamScore: awayTeamScore ?? this.awayTeamScore,
      homeTeamId: homeTeamId ?? this.homeTeamId,
      awayTeamId: awayTeamId ?? this.awayTeamId,
      homeTeamName: homeTeamName ?? this.homeTeamName,
      awayTeamName: awayTeamName ?? this.awayTeamName,
      stageName: stageName ?? this.stageName,
      competitionName: competitionName ?? this.competitionName,
      gameWinnerId: gameWinnerId ?? this.gameWinnerId,
    );
  }

  @override
  List<Object?> get props => [
        id,
        stageId,
        competitionId,
        gameDate,
        gameLocation,
        gameStatus,
        homeTeamScore,
        awayTeamScore,
        homeTeamId,
        awayTeamId,
        homeTeamName,
        awayTeamName,
        stageName,
        competitionName,
        gameWinnerId,
      ];
}
