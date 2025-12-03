import 'package:equatable/equatable.dart';
import 'package:basketmanager/core/utils/json_parser.dart';

enum UserRole {
  admin,
  coach,
  player,
  judge;

  String get displayName {
    switch (this) {
      case UserRole.admin:
        return 'Администратор';
      case UserRole.coach:
        return 'Тренер';
      case UserRole.player:
        return 'Игрок';
      case UserRole.judge:
        return 'Судья';
    }
  }

  static UserRole fromString(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'coach':
        return UserRole.coach;
      case 'player':
        return UserRole.player;
      case 'judge':
        return UserRole.judge;
      default:
        throw ArgumentError('Unknown role: $role');
    }
  }
}

class User extends Equatable {
  final int id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final UserRole role;
  final bool isStaff;
  final bool isActive;
  final bool isSuperuser;
  final DateTime dateJoined;
  final DateTime? lastLogin;

  // Профили в зависимости от роли
  final Map<String, dynamic>? coachProfile;
  final Map<String, dynamic>? playerProfile;
  final Map<String, dynamic>? judgeProfile;

  const User({
    required this.id,
    required this.username,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.isStaff = false,
    this.isActive = true,
    this.isSuperuser = false,
    required this.dateJoined,
    this.lastLogin,
    this.coachProfile,
    this.playerProfile,
    this.judgeProfile,
  });

  // Computed properties
  bool get isAdmin => role == UserRole.admin || isSuperuser;
  bool get isCoach => role == UserRole.coach;
  bool get isPlayer => role == UserRole.player;
  bool get isJudge => role == UserRole.judge;

  String get fullName => '$firstName $lastName'.trim();
  
  // Получить ID тренера из профиля
  int? get coachId {
    if (coachProfile == null) return null;
    return coachProfile!['coach_id'] ?? coachProfile!['id'];
  }
  
  // Получить ID команды тренера из профиля
  int? get coachTeamId {
    if (coachProfile == null) return null;
    return coachProfile!['team_id'] ?? coachProfile!['team'];
  }
  
  // Получить ID игрока из профиля
  int? get playerId {
    if (playerProfile == null) return null;
    return playerProfile!['player_id'] ?? playerProfile!['id'];
  }
  
  // Получить ID команды игрока из профиля
  int? get playerTeamId {
    if (playerProfile == null) return null;
    return playerProfile!['team_id'] ?? playerProfile!['team'];
  }
  
  // Получить ID судьи из профиля
  int? get judgeId {
    if (judgeProfile == null) return null;
    return judgeProfile!['judge_id'] ?? judgeProfile!['id'];
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: JsonParser.parseInt(json['id']),
      username: JsonParser.parseString(json['username']),
      email: JsonParser.parseString(json['email']),
      firstName: JsonParser.parseString(json['first_name']),
      lastName: JsonParser.parseString(json['last_name']),
      role: UserRole.fromString(JsonParser.parseString(json['role'])),
      isStaff: json['is_staff'] ?? false,
      isActive: json['is_active'] ?? true,
      isSuperuser: json['is_superuser'] ?? false,
      dateJoined: JsonParser.parseDateTime(json['date_joined']) ?? DateTime.now(),
      lastLogin: JsonParser.parseNullableDateTime(json['last_login']),
      coachProfile: json['coach_profile'] as Map<String, dynamic>?,
      playerProfile: json['player_profile'] as Map<String, dynamic>?,
      judgeProfile: json['judge_profile'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'role': role.name,
      'is_staff': isStaff,
      'is_active': isActive,
      'is_superuser': isSuperuser,
      'date_joined': dateJoined.toIso8601String(),
      'last_login': lastLogin?.toIso8601String(),
      'coach_profile': coachProfile,
      'player_profile': playerProfile,
      'judge_profile': judgeProfile,
    };
  }

  User copyWith({
    int? id,
    String? username,
    String? email,
    String? firstName,
    String? lastName,
    UserRole? role,
    bool? isStaff,
    bool? isActive,
    bool? isSuperuser,
    DateTime? dateJoined,
    DateTime? lastLogin,
    Map<String, dynamic>? coachProfile,
    Map<String, dynamic>? playerProfile,
    Map<String, dynamic>? judgeProfile,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      role: role ?? this.role,
      isStaff: isStaff ?? this.isStaff,
      isActive: isActive ?? this.isActive,
      isSuperuser: isSuperuser ?? this.isSuperuser,
      dateJoined: dateJoined ?? this.dateJoined,
      lastLogin: lastLogin ?? this.lastLogin,
      coachProfile: coachProfile ?? this.coachProfile,
      playerProfile: playerProfile ?? this.playerProfile,
      judgeProfile: judgeProfile ?? this.judgeProfile,
    );
  }

  @override
  List<Object?> get props => [
        id,
        username,
        email,
        firstName,
        lastName,
        role,
        isStaff,
        isActive,
        isSuperuser,
        dateJoined,
        lastLogin,
        coachProfile,
        playerProfile,
        judgeProfile,
      ];
}


