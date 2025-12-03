import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/utils/json_parser.dart';

class Team extends Equatable {
  final int id;
  final String teamName;
  final String teamCity;
  final String? teamLogo;

  const Team({
    required this.id,
    required this.teamName,
    required this.teamCity,
    this.teamLogo,
  });

  factory Team.fromJson(Map<String, dynamic> json) {
    return Team(
      id: JsonParser.parseInt(json['team_id'] ?? json['id']),
      teamName: JsonParser.parseString(json['team_name']),
      teamCity: JsonParser.parseString(json['team_city']),
      teamLogo: JsonParser.parseNullableString(json['team_logo']),
    );
  }

  Map<String, dynamic> toJson() {
    final json = {
      'team_name': teamName,
      'team_city': teamCity,
      'team_logo': teamLogo,
    };
    
    // Добавляем ID только если он валидный (не -1)
    if (id > 0) {
      json['team_id'] = id.toString();
    }
    
    return json;
  }

  Team copyWith({
    int? id,
    String? teamName,
    String? teamCity,
    String? teamLogo,
  }) {
    return Team(
      id: id ?? this.id,
      teamName: teamName ?? this.teamName,
      teamCity: teamCity ?? this.teamCity,
      teamLogo: teamLogo ?? this.teamLogo,
    );
  }

  @override
  List<Object?> get props => [id, teamName, teamCity, teamLogo];
}
