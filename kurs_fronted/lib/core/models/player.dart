import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/utils/json_parser.dart';

class Player extends Equatable {
  final int id;
  final int? userId;  // Связь с пользователем (может быть null)
  final int teamId;
  final String playerFullName;
  final int playerAge;
  final int? playerWeight;
  final String playerGender;
  final String playerNumberPhone;
  final DateTime playerDateOfBirth;
  final int? playerHeight;

  const Player({
    required this.id,
    this.userId,
    required this.teamId,
    required this.playerFullName,
    required this.playerAge,
    this.playerWeight,
    required this.playerGender,
    required this.playerNumberPhone,
    required this.playerDateOfBirth,
    this.playerHeight,
  });

  factory Player.fromJson(Map<String, dynamic> json) {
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
    
    return Player(
      id: JsonParser.parseInt(json['player_id'] ?? json['id']),
      userId: userId,
      teamId: JsonParser.parseInt(json['team_id'] ?? json['team']),
      playerFullName: JsonParser.parseString(json['player_full_name']),
      playerAge: JsonParser.parseInt(json['player_age']),
      playerWeight: JsonParser.parseNullableInt(json['player_weight']),
      playerGender: _normalizeGender(JsonParser.parseString(json['player_gender'])),
      playerNumberPhone: JsonParser.parseString(json['player_number_phone']),
      playerDateOfBirth: JsonParser.parseDateTime(json['player_date_of_birth']) ?? DateTime.now(),
      playerHeight: JsonParser.parseNullableInt(json['player_height']),
    );
  }

  // Нормализация пола для корректного отображения
  static String _normalizeGender(String gender) {
    final normalized = gender.trim().toLowerCase();
    if (normalized == 'м' || normalized == 'мужской' || normalized == 'male') {
      return 'Мужской';
    } else if (normalized == 'ж' || normalized == 'женский' || normalized == 'female') {
      return 'Женский';
    }
    return gender.trim(); // Возвращаем как есть, если не распознали
  }

  Map<String, dynamic> toJson() {
    final json = {
      'team': teamId,
      'player_full_name': playerFullName,
      'player_age': playerAge,
      'player_weight': playerWeight,
      'player_gender': _convertGenderForApi(playerGender),
      'player_number_phone': playerNumberPhone,
      'player_date_of_birth': playerDateOfBirth.toIso8601String().split('T')[0],
      'player_height': playerHeight,
    };

    // Добавляем ID только если он валидный (не -1)
    if (id > 0) {
      json['player_id'] = id;
    }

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

  // Конвертация пола для отправки на API
  static String _convertGenderForApi(String gender) {
    switch (gender.toLowerCase().trim()) {
      case 'мужской':
        return 'М';
      case 'женский':
        return 'Ж';
      default:
        return gender.trim();
    }
  }

  Player copyWith({
    int? id,
    int? userId,
    int? teamId,
    String? playerFullName,
    int? playerAge,
    int? playerWeight,
    String? playerGender,
    String? playerNumberPhone,
    DateTime? playerDateOfBirth,
    int? playerHeight,
  }) {
    return Player(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      teamId: teamId ?? this.teamId,
      playerFullName: playerFullName ?? this.playerFullName,
      playerAge: playerAge ?? this.playerAge,
      playerWeight: playerWeight ?? this.playerWeight,
      playerGender: playerGender ?? this.playerGender,
      playerNumberPhone: playerNumberPhone ?? this.playerNumberPhone,
      playerDateOfBirth: playerDateOfBirth ?? this.playerDateOfBirth,
      playerHeight: playerHeight ?? this.playerHeight,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        teamId,
        playerFullName,
        playerAge,
        playerWeight,
        playerGender,
        playerNumberPhone,
        playerDateOfBirth,
        playerHeight,
      ];
}
