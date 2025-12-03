import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/utils/json_parser.dart';

class Statistics extends Equatable {
  final int? id; // statistics_id из backend
  final int playerId;
  final int gameId;
  final int statisticsPoints;
  final int statisticsRebounds;
  final int statisticsAssists;
  final int statisticsBlocks;
  final int statisticsSteals;
  final int statisticsFouls;
  
  // Дополнительные поля (read-only)
  final String? playerName;
  final String? teamName;
  final String? gameInfo;
  final DateTime? gameDate;
  final String? gameTime;

  const Statistics({
    this.id,
    required this.playerId,
    required this.gameId,
    required this.statisticsPoints,
    required this.statisticsRebounds,
    required this.statisticsAssists,
    required this.statisticsBlocks,
    required this.statisticsSteals,
    required this.statisticsFouls,
    this.playerName,
    this.teamName,
    this.gameInfo,
    this.gameDate,
    this.gameTime,
  });

  factory Statistics.fromJson(Map<String, dynamic> json) {
    return Statistics(
      // Поддерживаем оба варианта: 'id' и 'statistics_id'
      id: JsonParser.parseInt(json['statistics_id'] ?? json['id']),
      playerId: JsonParser.parseInt(json['player']),
      gameId: JsonParser.parseInt(json['game']),
      statisticsPoints: JsonParser.parseInt(json['statistics_points']),
      statisticsRebounds: JsonParser.parseInt(json['statistics_rebounds']),
      statisticsAssists: JsonParser.parseInt(json['statistics_assists']),
      statisticsBlocks: JsonParser.parseInt(json['statistics_blocks']),
      statisticsSteals: JsonParser.parseInt(json['statistics_steals']),
      statisticsFouls: JsonParser.parseInt(json['statistics_fouls']),
      playerName: JsonParser.parseNullableString(json['player_name']),
      teamName: JsonParser.parseNullableString(json['team_name']),
      gameInfo: JsonParser.parseNullableString(json['game_info']),
      gameDate: JsonParser.parseNullableDateTime(json['game_date']),
      gameTime: JsonParser.parseNullableString(json['game_time']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'player': playerId,
      'game': gameId,
      'statistics_points': statisticsPoints,
      'statistics_rebounds': statisticsRebounds,
      'statistics_assists': statisticsAssists,
      'statistics_blocks': statisticsBlocks,
      'statistics_steals': statisticsSteals,
      'statistics_fouls': statisticsFouls,
      // player_name и game_info не отправляем - они read-only
    };
  }

  Statistics copyWith({
    int? id,
    int? playerId,
    int? gameId,
    int? statisticsPoints,
    int? statisticsRebounds,
    int? statisticsAssists,
    int? statisticsBlocks,
    int? statisticsSteals,
    int? statisticsFouls,
    String? playerName,
    String? gameInfo,
  }) {
    return Statistics(
      id: id ?? this.id,
      playerId: playerId ?? this.playerId,
      gameId: gameId ?? this.gameId,
      statisticsPoints: statisticsPoints ?? this.statisticsPoints,
      statisticsRebounds: statisticsRebounds ?? this.statisticsRebounds,
      statisticsAssists: statisticsAssists ?? this.statisticsAssists,
      statisticsBlocks: statisticsBlocks ?? this.statisticsBlocks,
      statisticsSteals: statisticsSteals ?? this.statisticsSteals,
      statisticsFouls: statisticsFouls ?? this.statisticsFouls,
      playerName: playerName ?? this.playerName,
      gameInfo: gameInfo ?? this.gameInfo,
    );
  }

  @override
  List<Object?> get props => [
        id,
        playerId,
        gameId,
        statisticsPoints,
        statisticsRebounds,
        statisticsAssists,
        statisticsBlocks,
        statisticsSteals,
        statisticsFouls,
        playerName,
        gameInfo,
      ];
}