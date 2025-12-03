import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/utils/json_parser.dart';

/// Модель заявки на участие в соревновании
class Application extends Equatable {
  final int id;
  final int competitionId;
  final int coachId; // Обязательное поле (через тренера определяется команда)
  final String applicationStatus; // 'pending', 'approved', 'rejected'
  final String? applicationData;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  
  // Дополнительные поля из API (для удобства отображения)
  final String? competitionName;
  final String? coachName;

  const Application({
    required this.id,
    required this.competitionId,
    required this.coachId,
    required this.applicationStatus,
    this.applicationData,
    this.createdAt,
    this.updatedAt,
    this.competitionName,
    this.coachName,
  });

  factory Application.fromJson(Map<String, dynamic> json) {
    return Application(
      id: JsonParser.parseInt(json['application_id'] ?? json['id']),
      competitionId: JsonParser.parseInt(json['competition']),
      coachId: JsonParser.parseInt(json['coach']),
      applicationStatus: JsonParser.parseString(json['application_status'], defaultValue: 'pending'),
      applicationData: JsonParser.parseNullableString(json['application_data']),
      createdAt: JsonParser.parseNullableDateTime(json['created_at']),
      updatedAt: JsonParser.parseNullableDateTime(json['updated_at']),
      competitionName: JsonParser.parseNullableString(json['competition_name']),
      coachName: JsonParser.parseNullableString(json['coach_name']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id > 0) 'application_id': id,
      'competition': competitionId,
      'coach': coachId,
      'application_status': applicationStatus,
      'application_data': applicationData ?? '{}', // Всегда отправляем, по умолчанию пустой JSON
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  Application copyWith({
    int? id,
    int? competitionId,
    int? coachId,
    String? applicationStatus,
    String? applicationData,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? competitionName,
    String? coachName,
  }) {
    return Application(
      id: id ?? this.id,
      competitionId: competitionId ?? this.competitionId,
      coachId: coachId ?? this.coachId,
      applicationStatus: applicationStatus ?? this.applicationStatus,
      applicationData: applicationData ?? this.applicationData,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      competitionName: competitionName ?? this.competitionName,
      coachName: coachName ?? this.coachName,
    );
  }

  /// Проверка, одобрена ли заявка
  bool get isApproved => applicationStatus == 'approved';

  /// Проверка, ожидает ли заявка рассмотрения
  bool get isPending => applicationStatus == 'pending';

  /// Проверка, отклонена ли заявка
  bool get isRejected => applicationStatus == 'rejected';

  @override
  List<Object?> get props => [
        id,
        competitionId,
        coachId,
        applicationStatus,
        applicationData,
        createdAt,
        updatedAt,
        competitionName,
        coachName,
      ];
}

