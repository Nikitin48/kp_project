import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/utils/json_parser.dart';

class Competition extends Equatable {
  final int id;
  final String competitionName;
  final DateTime competitionDateBegin;
  final DateTime competitionDateEnd;
  final String competitionPlace;

  const Competition({
    required this.id,
    required this.competitionName,
    required this.competitionDateBegin,
    required this.competitionDateEnd,
    required this.competitionPlace,
  });

  factory Competition.fromJson(Map<String, dynamic> json) {
    return Competition(
      id: JsonParser.parseInt(json['competition_id'] ?? json['id']),
      competitionName: JsonParser.parseString(json['competition_name']),
      competitionDateBegin: JsonParser.parseDateTime(json['competiiton_date_begin']) ?? DateTime.now(),
      competitionDateEnd: JsonParser.parseDateTime(json['competiiton_date_end']) ?? DateTime.now(),
      competitionPlace: JsonParser.parseString(json['competition_place']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'competition_name': competitionName,
      'competiiton_date_begin': competitionDateBegin.toIso8601String().split('T')[0],
      'competiiton_date_end': competitionDateEnd.toIso8601String().split('T')[0],
      'competition_place': competitionPlace,
    };
  }

  Competition copyWith({
    int? id,
    String? competitionName,
    DateTime? competitionDateBegin,
    DateTime? competitionDateEnd,
    String? competitionPlace,
  }) {
    return Competition(
      id: id ?? this.id,
      competitionName: competitionName ?? this.competitionName,
      competitionDateBegin: competitionDateBegin ?? this.competitionDateBegin,
      competitionDateEnd: competitionDateEnd ?? this.competitionDateEnd,
      competitionPlace: competitionPlace ?? this.competitionPlace,
    );
  }

  @override
  List<Object?> get props => [
        id,
        competitionName,
        competitionDateBegin,
        competitionDateEnd,
        competitionPlace,
      ];
}
