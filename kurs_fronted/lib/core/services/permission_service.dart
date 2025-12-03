import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/user.dart';

/// Типы действий, которые могут выполняться в системе
enum PermissionAction {
  // CRUD операции
  create,
  read,
  update,
  delete,
  
  // Специальные действия
  approveApplication,
  rejectApplication,
  assignJudge,
  manageStatistics,
  manageOwnTeam,
  manageOwnProfile,
}

/// Ресурсы (сущности) системы
enum PermissionResource {
  users,
  teams,
  players,
  coaches,
  competitions,
  stages,
  games,
  judges,
  judging,
  statistics,
  applications,
}

/// Сервис для проверки прав доступа на основе ролей
@singleton
class PermissionService {
  /// Проверить, может ли пользователь выполнить действие над ресурсом
  bool canPerformAction({
    required User user,
    required PermissionAction action,
    required PermissionResource resource,
    Map<String, dynamic>? context,
  }) {
    // Администраторы имеют полный доступ ко всему
    if (user.isAdmin) {
      return true;
    }

    // Проверяем права для каждой роли
    switch (user.role) {
      case UserRole.admin:
        return true; // Админ может все

      case UserRole.coach:
        return _checkCoachPermissions(action, resource, context);

      case UserRole.player:
        return _checkPlayerPermissions(action, resource, context);

      case UserRole.judge:
        return _checkJudgePermissions(action, resource, context);
    }
  }

  /// Проверка прав для тренера
  bool _checkCoachPermissions(
    PermissionAction action,
    PermissionResource resource,
    Map<String, dynamic>? context,
  ) {
    // Тренер может только читать большинство ресурсов
    if (action == PermissionAction.read) {
      return true; // Тренер имеет полный доступ к просмотру всего
    }

    // Специфические права для каждого ресурса
    switch (resource) {
      case PermissionResource.players:
        // Тренер может управлять игроками ТОЛЬКО своей команды
        if (action == PermissionAction.create || 
            action == PermissionAction.update) {
          return context?['isOwnTeam'] == true;
        }
        return false;

      case PermissionResource.coaches:
        // Тренер может обновлять ТОЛЬКО свой профиль
        if (action == PermissionAction.update) {
          return context?['isOwnProfile'] == true;
        }
        return false;

      case PermissionResource.applications:
        // Тренер может создавать и редактировать свои заявки
        if (action == PermissionAction.create) {
          return true;
        }
        if (action == PermissionAction.update) {
          return context?['isOwnApplication'] == true;
        }
        return false;

      default:
        return false; // Остальные ресурсы - только чтение
    }
  }

  /// Проверка прав для игрока
  bool _checkPlayerPermissions(
    PermissionAction action,
    PermissionResource resource,
    Map<String, dynamic>? context,
  ) {
    // Игрок может только читать
    if (action == PermissionAction.read) {
      return true; // Игрок может просматривать все
    }

    // Единственное исключение - обновление своего профиля
    if (resource == PermissionResource.players && 
        action == PermissionAction.update) {
      return context?['isOwnProfile'] == true;
    }

    return false; // Все остальное запрещено
  }

  /// Проверка прав для судьи
  bool _checkJudgePermissions(
    PermissionAction action,
    PermissionResource resource,
    Map<String, dynamic>? context,
  ) {
    // Судья может читать все
    if (action == PermissionAction.read) {
      return true;
    }

    // Судья может управлять статистикой ТОЛЬКО назначенных матчей
    if (resource == PermissionResource.statistics) {
      if (action == PermissionAction.create || 
          action == PermissionAction.update) {
        return context?['isAssignedGame'] == true;
      }
    }

    // Судья может обновлять свой профиль
    if (resource == PermissionResource.judges && 
        action == PermissionAction.update) {
      return context?['isOwnProfile'] == true;
    }

    return false;
  }

  /// Проверить, может ли пользователь создавать команды
  bool canCreateTeams(User user) {
    return user.isAdmin;
  }

  /// Проверить, может ли пользователь создавать игры
  bool canCreateGames(User user) {
    return user.isAdmin;
  }

  /// Проверить, может ли пользователь создавать соревнования
  bool canCreateCompetitions(User user) {
    return user.isAdmin;
  }

  /// Проверить, может ли пользователь создавать игроков
  bool canCreatePlayers(User user) {
    return user.isAdmin || user.isCoach;
  }

  /// Проверить, может ли пользователь одобрять/отклонять заявки
  bool canManageApplications(User user) {
    return user.isAdmin;
  }

  /// Проверить, может ли пользователь назначать судей
  bool canAssignJudges(User user) {
    return user.isAdmin;
  }

  /// Проверить, может ли пользователь редактировать статистику
  bool canEditStatistics(User user, {bool isAssignedGame = false}) {
    if (user.isAdmin) return true;
    if (user.isJudge && isAssignedGame) return true;
    return false;
  }

  /// Проверить, может ли пользователь удалять команды
  bool canDeleteTeams(User user) {
    return user.isAdmin;
  }

  /// Проверить, может ли пользователь удалять игроков
  bool canDeletePlayers(User user) {
    return user.isAdmin;
  }

  /// Проверить, может ли пользователь создавать заявки
  bool canCreateApplications(User user) {
    return user.isAdmin || user.isCoach;
  }

  /// Проверить, показывать ли навигационный элемент
  bool shouldShowNavigationItem(User user, String itemKey) {
    switch (itemKey) {
      case 'teams':
        return true; // Все могут видеть команды
      
      case 'games':
        return true; // Все могут видеть игры
      
      case 'competitions':
        return true; // Все могут видеть соревнования
      
      case 'statistics':
        return true; // Все могут видеть статистику
      
      case 'applications':
        return true; // Все могут видеть заявки
      
      case 'judging_management':
        return user.isAdmin; // Только админы могут назначать судей
      
      case 'coaches':
        return true; // Все могут видеть тренеров
      
      default:
        return false;
    }
  }

  /// Получить список доступных действий для пользователя и ресурса
  List<PermissionAction> getAvailableActions({
    required User user,
    required PermissionResource resource,
    Map<String, dynamic>? context,
  }) {
    final actions = <PermissionAction>[];
    
    for (final action in PermissionAction.values) {
      if (canPerformAction(
        user: user,
        action: action,
        resource: resource,
        context: context,
      )) {
        actions.add(action);
      }
    }
    
    return actions;
  }

  /// Получить описание роли пользователя
  String getRoleDescription(User user) {
    switch (user.role) {
      case UserRole.admin:
        return 'Полный доступ ко всем функциям системы';
      
      case UserRole.coach:
        return 'Управление своей командой и подача заявок';
      
      case UserRole.player:
        return 'Просмотр личной статистики и расписания';
      
      case UserRole.judge:
        return 'Внесение результатов назначенных матчей';
    }
  }

  /// Получить список возможностей роли
  List<String> getRoleCapabilities(User user) {
    switch (user.role) {
      case UserRole.admin:
        return [
          'Создание и настройка турниров',
          'Утверждение заявок команд',
          'Формирование сетки матчей',
          'Назначение судей на матчи',
          'Управление всеми командами и игроками',
          'Создание отчетов и статистики',
        ];
      
      case UserRole.coach:
        return [
          'Подача заявок на турниры',
          'Управление составом команды (до 8 игроков)',
          'Просмотр расписания всех матчей',
          'Анализ статистики игроков',
          'Редактирование своего профиля',
        ];
      
      case UserRole.player:
        return [
          'Просмотр своей статистики',
          'Просмотр расписания команды',
          'Обновление своего профиля',
          'Просмотр информации о турнирах',
        ];
      
      case UserRole.judge:
        return [
          'Внесение результатов матчей',
          'Обновление статистики игроков',
          'Просмотр всей информации по турниру',
          'Управление только назначенными матчами',
        ];
    }
  }
}

