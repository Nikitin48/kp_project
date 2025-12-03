import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/utils/json_parser.dart';

/// Модель этапа соревнования (1/8, 1/4, 1/2, Финал и т.д.)
class Stage extends Equatable {
  final int? id;
  final String stageName;
  final int competitionId;
  final int? stageOrder; // Порядок этапа (для сортировки)
  final String? stageType; // 'group' или 'playoff'

  const Stage({
    this.id,
    required this.stageName,
    required this.competitionId,
    this.stageOrder,
    this.stageType,
  });

  factory Stage.fromJson(Map<String, dynamic> json) {
    return Stage(
      id: JsonParser.parseInt(json['stage_id'] ?? json['id']),
      stageName: JsonParser.parseString(json['stage_name']),
      competitionId: JsonParser.parseInt(json['competition']),
      stageOrder: JsonParser.parseInt(json['stage_order']),
      stageType: JsonParser.parseNullableString(json['stage_type']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'stage_id': id,
      'stage_name': stageName,
      'competition': competitionId,
      if (stageOrder != null) 'stage_order': stageOrder,
      if (stageType != null) 'stage_type': stageType,
    };
  }

  Stage copyWith({
    int? id,
    String? stageName,
    int? competitionId,
    int? stageOrder,
    String? stageType,
  }) {
    return Stage(
      id: id ?? this.id,
      stageName: stageName ?? this.stageName,
      competitionId: competitionId ?? this.competitionId,
      stageOrder: stageOrder ?? this.stageOrder,
      stageType: stageType ?? this.stageType,
    );
  }

  @override
  List<Object?> get props => [id, stageName, competitionId, stageOrder, stageType];
}


