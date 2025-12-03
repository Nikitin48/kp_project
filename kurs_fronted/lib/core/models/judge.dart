import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/utils/json_parser.dart';

class Judge extends Equatable {
  final int id;
  final int? userId;  // Связь с пользователем (может быть null)
  final String judgeFullName;
  final DateTime? judgeDateBirth;
  final String? judgeGender;
  final String? judgeNumberPhone;
  final int? judgeExperience;  // Опыт работы в годах

  const Judge({
    required this.id,
    this.userId,
    required this.judgeFullName,
    this.judgeDateBirth,
    this.judgeGender,
    this.judgeNumberPhone,
    this.judgeExperience,
  });

  factory Judge.fromJson(Map<String, dynamic> json) {
    // Парсим userId - может быть null, объект или число
    int? userId;
    
    // Сначала проверяем user_id (может быть в некоторых ответах)
    if (json.containsKey('user_id') && json['user_id'] != null) {
      final user_id_value = json['user_id'];
      if (user_id_value is int && user_id_value > 0) {
        userId = user_id_value;
      }
    }
    // Затем проверяем user (основное поле в ответах сервера)
    else if (json.containsKey('user')) {
      final user_value = json['user'];
      if (user_value != null) {
        if (user_value is int && user_value > 0) {
          userId = user_value;
        } else if (user_value is Map) {
          // Если user - это объект, извлекаем id
          final user_id = user_value['id'];
          if (user_id is int && user_id > 0) {
            userId = user_id;
          }
        } else {
          // Пытаемся распарсить как строку
          final parsed = int.tryParse(user_value.toString());
          if (parsed != null && parsed > 0) {
            userId = parsed;
          }
        }
      }
    }
    
    // Если значение 0 или отрицательное, считаем null
    if (userId != null && userId <= 0) {
      userId = null;
    }
    
    return Judge(
      id: JsonParser.parseInt(json['judge_id'] ?? json['id']),
      userId: userId,
      judgeFullName: JsonParser.parseString(json['judge_full_name']),
      judgeDateBirth: JsonParser.parseNullableDateTime(json['judge_date_birth']),
      judgeGender: JsonParser.parseNullableString(json['judge_gender']),
      judgeNumberPhone: JsonParser.parseNullableString(json['judge_number_phone']),
      judgeExperience: JsonParser.parseNullableInt(json['judge_experience']),
    );
  }

  Map<String, dynamic> toJson() {
    final json = {
      if (id > 0) 'judge_id': id,
      'judge_full_name': judgeFullName,
      if (judgeDateBirth != null) 
        'judge_date_birth': judgeDateBirth!.toIso8601String().split('T')[0],
      if (judgeGender != null) 'judge_gender': judgeGender,
      if (judgeNumberPhone != null) 'judge_number_phone': judgeNumberPhone,
      if (judgeExperience != null) 'judge_experience': judgeExperience,
    };
    
    // ВАЖНО: Сервер ожидает поле "user", а не "user_id" (согласно документации)
    // user всегда включаем (даже если null) для возможности отвязки
    if (userId != null) {
      json['user'] = userId;
      // Также пробуем user_id на случай, если сервер поддерживает оба варианта
      json['user_id'] = userId;
    } else {
      // Для отвязки явно передаем null
      json['user'] = null;
      json['user_id'] = null;
    }
    
    return json;
  }

  Judge copyWith({
    int? id,
    int? userId,
    String? judgeFullName,
    DateTime? judgeDateBirth,
    String? judgeGender,
    String? judgeNumberPhone,
    int? judgeExperience,
  }) {
    return Judge(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      judgeFullName: judgeFullName ?? this.judgeFullName,
      judgeDateBirth: judgeDateBirth ?? this.judgeDateBirth,
      judgeGender: judgeGender ?? this.judgeGender,
      judgeNumberPhone: judgeNumberPhone ?? this.judgeNumberPhone,
      judgeExperience: judgeExperience ?? this.judgeExperience,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        judgeFullName,
        judgeDateBirth,
        judgeGender,
        judgeNumberPhone,
        judgeExperience,
      ];
}
