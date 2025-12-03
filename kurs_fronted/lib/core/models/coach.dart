import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:basketmanager/core/utils/json_parser.dart';

class Coach extends Equatable {
  final int id;
  final int? userId;  // Связь с пользователем (может быть null)
  final int teamId;
  final String coachFullName;
  final int coachAge;
  final String coachGender;
  final String? coachNumberPhone;

  const Coach({
    required this.id,
    this.userId,
    required this.teamId,
    required this.coachFullName,
    required this.coachAge,
    required this.coachGender,
    this.coachNumberPhone,
  });

  factory Coach.fromJson(Map<String, dynamic> json) {
    // Детальное логирование парсинга
    if (kDebugMode) {
      debugPrint('      🔄 Парсинг Coach из JSON:');
      debugPrint('         Исходный JSON: $json');
    }
    
    // Парсим userId - может быть null
    // ВАЖНО: Сервер возвращает поле "user", а не "user_id" (судя по ответам API)
    int? userId;
    
    // Сначала проверяем user_id (может быть в некоторых ответах)
    if (json.containsKey('user_id') && json['user_id'] != null) {
      final user_id_value = json['user_id'];
      if (kDebugMode) {
        debugPrint('         user_id найден в JSON: $user_id_value (тип: ${user_id_value.runtimeType})');
      }
      // Проверяем, что это не null (может быть явно null)
      if (user_id_value is int && user_id_value > 0) {
        userId = user_id_value;
        if (kDebugMode) {
          debugPrint('         → userId установлен из user_id: $userId');
        }
      } else if (user_id_value == null) {
        if (kDebugMode) {
          debugPrint('         → user_id = null, userId остается null');
        }
      }
    }
    // Затем проверяем user (основное поле в ответах сервера)
    else if (json.containsKey('user')) {
      final user_value = json['user'];
      if (kDebugMode) {
        debugPrint('         user найден в JSON: $user_value (тип: ${user_value.runtimeType})');
      }
      // Если user не null и это число
      if (user_value != null) {
        if (user_value is int && user_value > 0) {
          userId = user_value;
          if (kDebugMode) {
            debugPrint('         → userId установлен из user: $userId');
          }
        } else {
          // Пытаемся распарсить как строку
          try {
            final parsed = int.tryParse(user_value.toString());
            if (parsed != null && parsed > 0) {
              userId = parsed;
              if (kDebugMode) {
                debugPrint('         → userId установлен из user (после парсинга): $userId');
              }
            }
          } catch (_) {
            if (kDebugMode) {
              debugPrint('         → Не удалось распарсить user: $user_value');
            }
          }
        }
      } else {
        if (kDebugMode) {
          debugPrint('         → user = null, userId остается null');
        }
      }
    } else {
      if (kDebugMode) {
        debugPrint('         user_id и user отсутствуют в JSON → userId = null');
      }
    }
    
    // Если значение 0 или отрицательное, считаем null
    if (userId != null && userId <= 0) {
      if (kDebugMode) {
        debugPrint('         userId <= 0 ($userId), устанавливаем null');
      }
      userId = null;
    }
    
    if (kDebugMode && userId == null) {
      debugPrint('         ✅ Итоговый userId: null (тренер не привязан к пользователю)');
    } else if (kDebugMode) {
      debugPrint('         ✅ Итоговый userId: $userId (тренер привязан)');
    }
    
    final parsedCoach = Coach(
      id: JsonParser.parseInt(json['coach_id'] ?? json['id']),
      userId: userId,
      teamId: JsonParser.parseInt(json['team_id'] ?? json['team']),
      coachFullName: JsonParser.parseString(json['coach_full_name']),
      coachAge: JsonParser.parseInt(json['coach_age']),
      coachGender: JsonParser.parseString(json['coach_gender']),
      coachNumberPhone: JsonParser.parseNullableString(json['coach_number_phone']),
    );
    
    if (kDebugMode) {
      debugPrint('         ✅ Результат парсинга:');
      debugPrint('            - id: ${parsedCoach.id}');
      debugPrint('            - userId: ${parsedCoach.userId ?? "null"}');
      debugPrint('            - teamId: ${parsedCoach.teamId}');
      debugPrint('            - coachFullName: ${parsedCoach.coachFullName}');
    }
    
    return parsedCoach;
  }

  Map<String, dynamic> toJson() {
    if (kDebugMode) {
      debugPrint('      🔄 Преобразование Coach в JSON:');
      debugPrint('         Исходные данные:');
      debugPrint('            - id: $id');
      debugPrint('            - userId: ${userId ?? "null"}');
      debugPrint('            - teamId: $teamId');
      debugPrint('            - coachFullName: $coachFullName');
      debugPrint('            - coachAge: $coachAge');
      debugPrint('            - coachGender: $coachGender');
      debugPrint('            - coachNumberPhone: ${coachNumberPhone ?? "null"}');
    }
    
    final json = <String, dynamic>{
      if (id > 0) 'coach_id': id,
      'team': teamId,
      'coach_full_name': coachFullName,
      'coach_age': coachAge,
      'coach_gender': coachGender,
      if (coachNumberPhone != null) 'coach_number_phone': coachNumberPhone,
    };
    
    // ВАЖНО: Сервер ожидает поле "user", а не "user_id" (судя по ответам API)
    // user всегда включаем (даже если null) для возможности отвязки
    if (userId != null) {
      json['user'] = userId;
      // Также пробуем user_id на случай, если сервер поддерживает оба варианта
      json['user_id'] = userId;
      if (kDebugMode) {
        debugPrint('         user добавлен: $userId (привязка к пользователю)');
        debugPrint('         user_id также добавлен: $userId (для совместимости)');
      }
    } else {
      // Для отвязки явно передаем null
      json['user'] = null;
      json['user_id'] = null;
      if (kDebugMode) {
        debugPrint('         user установлен в null (отвязка пользователя)');
        debugPrint('         user_id также установлен в null (для совместимости)');
      }
    }
    
    if (kDebugMode) {
      debugPrint('         ✅ Результат JSON:');
      json.forEach((key, value) {
        debugPrint('            "$key": ${value is String ? '"$value"' : value}');
      });
    }
    
    return json;
  }

  Coach copyWith({
    int? id,
    int? userId,
    int? teamId,
    String? coachFullName,
    int? coachAge,
    String? coachGender,
    String? coachNumberPhone,
  }) {
    return Coach(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      teamId: teamId ?? this.teamId,
      coachFullName: coachFullName ?? this.coachFullName,
      coachAge: coachAge ?? this.coachAge,
      coachGender: coachGender ?? this.coachGender,
      coachNumberPhone: coachNumberPhone ?? this.coachNumberPhone,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        teamId,
        coachFullName,
        coachAge,
        coachGender,
        coachNumberPhone,
      ];
}
