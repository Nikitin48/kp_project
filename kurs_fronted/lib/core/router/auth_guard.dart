import 'package:auto_route/auto_route.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/services/storage_service.dart';
import 'package:basketmanager/core/router/app_router.dart';

/// Guard для проверки аутентификации пользователя
class AuthGuard extends AutoRouteGuard {
  final StorageService _storageService = getIt<StorageService>();

  @override
  void onNavigation(NavigationResolver resolver, StackRouter router) {
    // Проверяем, аутентифицирован ли пользователь
    if (_storageService.isAuthenticated()) {
      // Пользователь аутентифицирован, разрешаем навигацию
      resolver.next(true);
    } else {
      // Пользователь не аутентифицирован, перенаправляем на логин
      router.push(const LoginRoute());
      resolver.next(false);
    }
  }
}

/// Guard для проверки роли пользователя
class RoleGuard extends AutoRouteGuard {
  final List<String> allowedRoles;
  final StorageService _storageService = getIt<StorageService>();

  RoleGuard(this.allowedRoles);

  @override
  void onNavigation(NavigationResolver resolver, StackRouter router) {
    // Проверяем аутентификацию
    if (!_storageService.isAuthenticated()) {
      router.push(const LoginRoute());
      resolver.next(false);
      return;
    }

    // Проверяем роль
    final userRole = _storageService.getUserRole();
    if (userRole != null && allowedRoles.contains(userRole)) {
      // Роль подходит, разрешаем навигацию
      resolver.next(true);
    } else {
      // Роль не подходит, показываем ошибку
      // TODO: Можно добавить специальную страницу "Доступ запрещен"
      router.maybePop();
      resolver.next(false);
    }
  }
}

