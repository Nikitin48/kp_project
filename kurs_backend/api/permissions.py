"""
Кастомные permissions для разных ролей пользователей
"""

from rest_framework import permissions


class IsAdmin(permissions.BasePermission):
    """Разрешение только для администраторов"""
    
    def has_permission(self, request, view):
        return request.user and request.user.is_authenticated and request.user.is_admin


class IsCoach(permissions.BasePermission):
    """Разрешение только для тренеров"""
    
    def has_permission(self, request, view):
        return request.user and request.user.is_authenticated and request.user.is_coach


class IsPlayer(permissions.BasePermission):
    """Разрешение только для игроков"""
    
    def has_permission(self, request, view):
        return request.user and request.user.is_authenticated and request.user.is_player


class IsJudge(permissions.BasePermission):
    """Разрешение только для судей"""
    
    def has_permission(self, request, view):
        return request.user and request.user.is_authenticated and request.user.is_judge


class IsAdminOrReadOnly(permissions.BasePermission):
    """
    Разрешение на чтение для всех, на изменение только для администраторов
    """
    
    def has_permission(self, request, view):
        if request.method in permissions.SAFE_METHODS:
            return True
        return request.user and request.user.is_authenticated and request.user.is_admin


class IsOwnerOrAdmin(permissions.BasePermission):
    """
    Разрешение на изменение только владельцу объекта или администратору
    """
    
    def has_object_permission(self, request, view, obj):
        # Чтение разрешено всем аутентифицированным
        if request.method in permissions.SAFE_METHODS:
            return request.user and request.user.is_authenticated
        
        # Администраторы могут все
        if request.user.is_admin:
            return True
        
        # Проверяем, является ли пользователь владельцем
        if hasattr(obj, 'user'):
            return obj.user == request.user
        
        return False


class IsCoachOfTeam(permissions.BasePermission):
    """
    Разрешение для тренера только на объекты его команды
    """
    
    def has_object_permission(self, request, view, obj):
        # Чтение разрешено всем аутентифицированным
        if request.method in permissions.SAFE_METHODS:
            return request.user and request.user.is_authenticated
        
        # Администраторы могут все
        if request.user.is_admin:
            return True
        
        # Тренер может изменять только объекты своей команды
        if request.user.is_coach:
            try:
                coach_profile = request.user.coach_profile
                if hasattr(obj, 'team'):
                    return obj.team == coach_profile.team
                elif hasattr(obj, 'coach'):
                    return obj.coach == coach_profile
            except:
                return False
        
        return False


class IsPlayerOfTeam(permissions.BasePermission):
    """
    Разрешение для игрока только на свои объекты
    """
    
    def has_object_permission(self, request, view, obj):
        # Чтение разрешено всем аутентифицированным
        if request.method in permissions.SAFE_METHODS:
            return request.user and request.user.is_authenticated
        
        # Администраторы могут все
        if request.user.is_admin:
            return True
        
        # Игрок может изменять только свои объекты
        if request.user.is_player:
            try:
                player_profile = request.user.player_profile
                if hasattr(obj, 'player'):
                    return obj.player == player_profile
                return obj == player_profile
            except:
                return False
        
        return False


class CanManageApplications(permissions.BasePermission):
    """
    Разрешение на управление заявками:
    - Администраторы могут одобрять/отклонять
    - Тренеры могут создавать и редактировать свои заявки
    """
    
    def has_permission(self, request, view):
        if not request.user or not request.user.is_authenticated:
            return False
        
        # Администраторы и тренеры могут работать с заявками
        return request.user.is_admin or request.user.is_coach
    
    def has_object_permission(self, request, view, obj):
        if not request.user or not request.user.is_authenticated:
            return False
        
        # Администраторы могут все
        if request.user.is_admin:
            return True
        
        # Тренеры могут изменять только свои заявки
        if request.user.is_coach:
            try:
                coach_profile = request.user.coach_profile
                return obj.coach == coach_profile
            except:
                return False
        
        return False


class CanManageGames(permissions.BasePermission):
    """
    Разрешение на управление играми:
    - Администраторы могут создавать и изменять игры
    - Судьи могут просматривать игры, на которые назначены
    """
    
    def has_permission(self, request, view):
        if not request.user or not request.user.is_authenticated:
            return False
        
        # Чтение доступно всем аутентифицированным
        if request.method in permissions.SAFE_METHODS:
            return True
        
        # Создание и изменение только для администраторов
        return request.user.is_admin
    
    def has_object_permission(self, request, view, obj):
        if not request.user or not request.user.is_authenticated:
            return False
        
        # Чтение доступно всем аутентифицированным
        if request.method in permissions.SAFE_METHODS:
            return True
        
        # Изменение только для администраторов
        return request.user.is_admin


class CanManageStatistics(permissions.BasePermission):
    """
    Разрешение на управление статистикой:
    - Администраторы и судьи могут изменять статистику
    - Игроки могут только просматривать свою статистику
    """
    
    def has_permission(self, request, view):
        if not request.user or not request.user.is_authenticated:
            return False
        
        # Чтение доступно всем аутентифицированным
        if request.method in permissions.SAFE_METHODS:
            return True
        
        # Изменение только для администраторов и судей
        return request.user.is_admin or request.user.is_judge
    
    def has_object_permission(self, request, view, obj):
        if not request.user or not request.user.is_authenticated:
            return False
        
        # Чтение доступно всем аутентифицированным
        if request.method in permissions.SAFE_METHODS:
            return True
        
        # Изменение только для администраторов и судей
        return request.user.is_admin or request.user.is_judge

