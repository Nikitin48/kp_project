from rest_framework import viewsets, status, generics
from rest_framework.decorators import action, api_view, permission_classes
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated, AllowAny
from rest_framework_simplejwt.tokens import RefreshToken
from django.contrib.auth import get_user_model, authenticate
from django.db.models import Q, Count, F, ExpressionWrapper, IntegerField
from django.db import connection
from django.utils import timezone
from .models import (
    Team, Coach, Player, Competition, Stage, Game, 
    Judge, Judging, Statistics, Application
)
from .serializers import (
    TeamSerializer, TeamDetailSerializer,
    CoachSerializer,
    PlayerSerializer, PlayerDetailSerializer,
    CompetitionSerializer, CompetitionDetailSerializer,
    StageSerializer, StageDetailSerializer,
    GameSerializer, GameDetailSerializer,
    JudgeSerializer, JudgeDetailSerializer,
    JudgingSerializer,
    StatisticsSerializer,
    ApplicationSerializer,
    UserSerializer, UserRegistrationSerializer, UserProfileSerializer,
    ChangePasswordSerializer
)
from .permissions import (
    IsAdmin, IsAdminOrReadOnly, IsCoachOfTeam, IsPlayerOfTeam,
    CanManageApplications, CanManageGames, CanManageStatistics
)

User = get_user_model()


# Authentication Views

@api_view(['POST'])
@permission_classes([AllowAny])
def register(request):
    """
    Регистрация нового пользователя
    
    POST /api/auth/register/
    Body: {
        "username": "user123",
        "email": "user@example.com",
        "password": "securepass123",
        "password_confirm": "securepass123",
        "first_name": "Иван",
        "last_name": "Иванов",
        "role": "player"  // admin, coach, player, judge
    }
    """
    serializer = UserRegistrationSerializer(data=request.data)
    if serializer.is_valid():
        user = serializer.save()
        
        # Генерируем токены
        refresh = RefreshToken.for_user(user)
        
        return Response({
            'message': 'Пользователь успешно зарегистрирован',
            'user': UserSerializer(user).data,
            'tokens': {
                'refresh': str(refresh),
                'access': str(refresh.access_token),
            }
        }, status=status.HTTP_201_CREATED)
    
    return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


@api_view(['POST'])
@permission_classes([AllowAny])
def login(request):
    """
    Вход пользователя
    
    POST /api/auth/login/
    Body: {
        "username": "user123",
        "password": "securepass123"
    }
    """
    username = request.data.get('username')
    password = request.data.get('password')
    
    if not username or not password:
        return Response(
            {'error': 'Необходимо указать username и password'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    user = authenticate(username=username, password=password)
    
    if user is None:
        return Response(
            {'error': 'Неверный логин или пароль'},
            status=status.HTTP_401_UNAUTHORIZED
        )
    
    # Генерируем токены
    refresh = RefreshToken.for_user(user)
    
    return Response({
        'message': 'Успешный вход',
        'user': UserSerializer(user).data,
        'tokens': {
            'refresh': str(refresh),
            'access': str(refresh.access_token),
        }
    })


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_profile(request):
    """
    Получить профиль текущего пользователя со всей связанной информацией
    
    GET /api/auth/profile/
    Headers: Authorization: Bearer <access_token>
    """
    serializer = UserProfileSerializer(request.user)
    return Response(serializer.data)


@api_view(['PUT', 'PATCH'])
@permission_classes([IsAuthenticated])
def update_profile(request):
    """
    Обновить профиль текущего пользователя
    
    PUT/PATCH /api/auth/profile/update/
    Headers: Authorization: Bearer <access_token>
    Body: {
        "email": "newemail@example.com",
        "first_name": "Новое Имя",
        "last_name": "Новая Фамилия"
    }
    """
    serializer = UserSerializer(request.user, data=request.data, partial=True)
    if serializer.is_valid():
        serializer.save()
        return Response({
            'message': 'Профиль успешно обновлен',
            'user': serializer.data
        })
    return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def change_password(request):
    """
    Изменить пароль текущего пользователя
    
    POST /api/auth/change-password/
    Headers: Authorization: Bearer <access_token>
    Body: {
        "old_password": "oldpass123",
        "new_password": "newpass123",
        "new_password_confirm": "newpass123"
    }
    """
    serializer = ChangePasswordSerializer(data=request.data)
    if serializer.is_valid():
        user = request.user
        
        # Проверяем старый пароль
        if not user.check_password(serializer.validated_data['old_password']):
            return Response(
                {'error': 'Неверный старый пароль'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Устанавливаем новый пароль
        user.set_password(serializer.validated_data['new_password'])
        user.save()
        
        return Response({'message': 'Пароль успешно изменен'})
    
    return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def list_users(request):
    """
    Получить список всех пользователей (только для администраторов)
    
    GET /api/auth/users/
    Headers: Authorization: Bearer <admin_access_token>
    Query params:
        - role: фильтр по роли (admin, coach, player, judge)
        - search: поиск по username, email, first_name, last_name
    """
    # Проверяем, что пользователь - администратор
    if not request.user.is_admin:
        return Response(
            {'error': 'Только администраторы могут просматривать список пользователей'},
            status=status.HTTP_403_FORBIDDEN
        )
    
    users = User.objects.all()
    
    # Фильтр по роли
    role = request.query_params.get('role')
    if role and role in ['admin', 'coach', 'player', 'judge']:
        users = users.filter(role=role)
    
    # Поиск
    search = request.query_params.get('search')
    if search:
        users = users.filter(
            Q(username__icontains=search) |
            Q(email__icontains=search) |
            Q(first_name__icontains=search) |
            Q(last_name__icontains=search)
        )
    
    # Сортировка
    users = users.order_by('username')
    
    serializer = UserSerializer(users, many=True)
    return Response({
        'count': users.count(),
        'users': serializer.data
    })


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_user_detail(request, user_id):
    """
    Получить детальную информацию о пользователе (только для администраторов)
    
    GET /api/auth/users/<user_id>/
    Headers: Authorization: Bearer <admin_access_token>
    """
    # Проверяем, что пользователь - администратор
    if not request.user.is_admin:
        return Response(
            {'error': 'Только администраторы могут просматривать информацию о пользователях'},
            status=status.HTTP_403_FORBIDDEN
        )
    
    try:
        user = User.objects.get(id=user_id)
    except User.DoesNotExist:
        return Response(
            {'error': f'Пользователь с ID {user_id} не найден'},
            status=status.HTTP_404_NOT_FOUND
        )
    
    serializer = UserProfileSerializer(user)
    return Response(serializer.data)


@api_view(['PATCH'])
@permission_classes([IsAuthenticated])
def change_user_role(request, user_id):
    """
    Изменить роль пользователя (только для администраторов)
    
    PATCH /api/auth/users/<user_id>/change-role/
    Headers: Authorization: Bearer <admin_access_token>
    Body: {
        "role": "coach"  # admin, coach, player, judge
    }
    """
    # Проверяем, что пользователь - администратор
    if not request.user.is_admin:
        return Response(
            {'error': 'Только администраторы могут изменять роли пользователей'},
            status=status.HTTP_403_FORBIDDEN
        )
    
    # Получаем пользователя
    try:
        user = User.objects.get(id=user_id)
    except User.DoesNotExist:
        return Response(
            {'error': f'Пользователь с ID {user_id} не найден'},
            status=status.HTTP_404_NOT_FOUND
        )
    
    # Получаем новую роль
    new_role = request.data.get('role')
    
    if not new_role:
        return Response(
            {'error': 'Необходимо указать роль'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    # Проверяем валидность роли
    valid_roles = ['admin', 'coach', 'player', 'judge']
    if new_role not in valid_roles:
        return Response(
            {'error': f'Неверная роль. Допустимые значения: {", ".join(valid_roles)}'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    # Изменяем роль
    old_role = user.role
    user.role = new_role
    user.save()
    
    return Response({
        'message': f'Роль пользователя {user.username} изменена с "{old_role}" на "{new_role}"',
        'user': UserSerializer(user).data
    })


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def logout(request):
    """
    Выход пользователя (blacklist refresh token)
    
    POST /api/auth/logout/
    Headers: Authorization: Bearer <access_token>
    Body: {
        "refresh": "<refresh_token>"
    }
    """
    try:
        refresh_token = request.data.get('refresh')
        if refresh_token:
            token = RefreshToken(refresh_token)
            token.blacklist()
        return Response({'message': 'Успешный выход'})
    except Exception as e:
        return Response(
            {'error': str(e)},
            status=status.HTTP_400_BAD_REQUEST
        )


class TeamViewSet(viewsets.ModelViewSet):
    """
    ViewSet для работы с командами.
    Права доступа:
    - Чтение: все аутентифицированные пользователи
    - Создание/изменение/удаление: только администраторы
    """
    queryset = Team.objects.all()
    serializer_class = TeamSerializer
    permission_classes = [IsAdminOrReadOnly]

    def get_serializer_class(self):
        if self.action == 'retrieve':
            return TeamDetailSerializer
        return TeamSerializer

    @action(detail=True, methods=['get'])
    def players(self, request, pk=None):
        """Получить всех игроков команды"""
        team = self.get_object()
        players = team.player_set.all()
        serializer = PlayerSerializer(players, many=True)
        return Response(serializer.data)

    @action(detail=True, methods=['get'])
    def coaches(self, request, pk=None):
        """Получить всех тренеров команды"""
        team = self.get_object()
        coaches = team.coach_set.all()
        serializer = CoachSerializer(coaches, many=True)
        return Response(serializer.data)

    @action(detail=False, methods=['get'])
    def search(self, request):
        """Поиск команд по названию, городу и другим параметрам"""
        query = request.query_params.get('q', '')
        city = request.query_params.get('city', '')
        sort_by = request.query_params.get('sort', 'team_name')  # team_name, team_city
        order = request.query_params.get('order', 'asc')  # asc, desc
        
        # Базовый queryset
        teams = Team.objects.all()
        
        # Поиск по тексту
        if query:
            teams = teams.filter(
                Q(team_name__icontains=query) | Q(team_city__icontains=query)
            )
        
        # Фильтрация по городу
        if city:
            teams = teams.filter(team_city__icontains=city)
        
        # Сортировка
        if sort_by in ['team_name', 'team_city']:
            if order == 'desc':
                sort_by = f'-{sort_by}'
            teams = teams.order_by(sort_by)
        
        # Пагинация
        page_size = int(request.query_params.get('page_size', 20))
        page = int(request.query_params.get('page', 1))
        
        start = (page - 1) * page_size
        end = start + page_size
        
        total_count = teams.count()
        teams_page = teams[start:end]
        
        serializer = self.get_serializer(teams_page, many=True)
        
        return Response({
            'results': serializer.data,
            'count': total_count,
            'page': page,
            'page_size': page_size,
            'total_pages': (total_count + page_size - 1) // page_size,
            'has_next': end < total_count,
            'has_previous': page > 1
        })

    @action(detail=False, methods=['get'])
    def search_by_player(self, request):
        """Поиск команд по имени игрока"""
        player_name = request.query_params.get('player_name', '')
        if player_name:
            teams = Team.objects.filter(
                player__player_full_name__icontains=player_name
            ).distinct()
            serializer = self.get_serializer(teams, many=True)
            return Response(serializer.data)
        return Response([])

    @action(detail=False, methods=['get'])
    def search_by_coach(self, request):
        """Поиск команд по имени тренера"""
        coach_name = request.query_params.get('coach_name', '')
        if coach_name:
            teams = Team.objects.filter(
                coach__coach_full_name__icontains=coach_name
            ).distinct()
            serializer = self.get_serializer(teams, many=True)
            return Response(serializer.data)
        return Response([])

    @action(detail=False, methods=['get'])
    def advanced_search(self, request):
        """Расширенный поиск команд с множественными критериями"""
        query = request.query_params.get('q', '')
        city = request.query_params.get('city', '')
        has_players = request.query_params.get('has_players', '')
        has_coaches = request.query_params.get('has_coaches', '')
        min_players = request.query_params.get('min_players', '')
        max_players = request.query_params.get('max_players', '')
        
        teams = Team.objects.all()
        
        # Поиск по тексту
        if query:
            teams = teams.filter(
                Q(team_name__icontains=query) | Q(team_city__icontains=query)
            )
        
        # Фильтрация по городу
        if city:
            teams = teams.filter(team_city__icontains=city)
        
        # Фильтрация по наличию игроков
        if has_players.lower() == 'true':
            teams = teams.filter(player__isnull=False).distinct()
        elif has_players.lower() == 'false':
            teams = teams.filter(player__isnull=True)
        
        # Фильтрация по наличию тренеров
        if has_coaches.lower() == 'true':
            teams = teams.filter(coach__isnull=False).distinct()
        elif has_coaches.lower() == 'false':
            teams = teams.filter(coach__isnull=True)
        
        # Фильтрация по количеству игроков
        if min_players:
            teams = teams.annotate(player_count=Count('player')).filter(
                player_count__gte=int(min_players)
            )
        
        if max_players:
            teams = teams.annotate(player_count=Count('player')).filter(
                player_count__lte=int(max_players)
            )
        
        serializer = self.get_serializer(teams, many=True)
        return Response(serializer.data)


class CoachViewSet(viewsets.ModelViewSet):
    """
    ViewSet для работы с тренерами.
    Права доступа:
    - Чтение: все аутентифицированные пользователи
    - Создание/удаление: только администраторы
    - Изменение: администраторы и тренер своего профиля
    """
    queryset = Coach.objects.all()
    serializer_class = CoachSerializer
    permission_classes = [IsAuthenticated]
    
    def get_permissions(self):
        """
        Устанавливаем разные права для разных действий
        """
        if self.action in ['create', 'destroy']:
            # Создание и удаление только для админов
            return [IsAdmin()]
        elif self.action in ['update', 'partial_update']:
            # Изменение для админов и владельца профиля
            return [IsAuthenticated()]
        return [IsAuthenticated()]
    
    def update(self, request, *args, **kwargs):
        """
        Обновление профиля тренера.
        Тренер может редактировать только свой профиль.
        """
        coach = self.get_object()
        
        # Проверяем права
        if not request.user.is_admin:
            # Тренер может редактировать только свой профиль
            if not (request.user.is_coach and 
                    hasattr(request.user, 'coach_profile') and 
                    request.user.coach_profile == coach):
                return Response(
                    {'error': 'Вы можете редактировать только свой профиль'},
                    status=status.HTTP_403_FORBIDDEN
                )
            
            # Тренер не может менять команду
            if 'team' in request.data:
                return Response(
                    {'error': 'Вы не можете изменить команду'},
                    status=status.HTTP_403_FORBIDDEN
                )
        
        return super().update(request, *args, **kwargs)
    
    def partial_update(self, request, *args, **kwargs):
        """
        Частичное обновление профиля тренера.
        """
        return self.update(request, *args, **kwargs)

    @action(detail=False, methods=['get'])
    def search(self, request):
        """Поиск тренеров по имени"""
        query = request.query_params.get('q', '')
        if query:
            coaches = Coach.objects.filter(coach_full_name__icontains=query)
            serializer = self.get_serializer(coaches, many=True)
            return Response(serializer.data)
        return Response([])

    def get_queryset(self):
        """
        Переопределяем queryset для поддержки фильтрации и сортировки
        """
        queryset = Coach.objects.all()
        
        # Фильтрация по команде
        team_id = self.request.query_params.get('team_id')
        if team_id:
            queryset = queryset.filter(team_id=team_id)
        
        # Сортировка
        sort_by = self.request.query_params.get('sort_by', 'coach_full_name')
        order = self.request.query_params.get('order', 'asc')
        
        # Валидация параметров сортировки
        valid_sort_fields = ['coach_full_name', 'coach_age', 'team__team_name']
        if sort_by not in valid_sort_fields:
            sort_by = 'coach_full_name'
        
        # Применяем сортировку
        if order == 'desc':
            sort_by = f'-{sort_by}'
        
        queryset = queryset.order_by(sort_by)
        
        return queryset

    @action(detail=False, methods=['get'])
    def filtered(self, request):
        """
        Расширенная фильтрация тренеров
        
        GET /api/coaches/filtered/
        Query params:
            - team_id: фильтр по ID команды
            - sort_by: поле для сортировки (name, age, team)
            - order: порядок сортировки (asc, desc)
        
        Примеры:
            GET /api/coaches/filtered/?sort_by=name&order=asc
            GET /api/coaches/filtered/?team_id=1&sort_by=age&order=desc
            GET /api/coaches/filtered/?sort_by=team&order=asc
        """
        queryset = Coach.objects.all()
        
        # Фильтрация по команде
        team_id = request.query_params.get('team_id')
        if team_id:
            queryset = queryset.filter(team_id=team_id)
        
        # Сортировка
        sort_by = request.query_params.get('sort_by', 'coach_full_name')
        order = request.query_params.get('order', 'asc')
        
        # Валидация параметров сортировки
        valid_sort_fields = {
            'name': 'coach_full_name',
            'age': 'coach_age',
            'team': 'team__team_name'
        }
        
        # Поддержка коротких имен
        if sort_by in valid_sort_fields:
            sort_by = valid_sort_fields[sort_by]
        elif sort_by not in ['coach_full_name', 'coach_age', 'team__team_name']:
            sort_by = 'coach_full_name'
        
        # Применяем сортировку
        if order == 'desc':
            sort_by = f'-{sort_by}'
        
        queryset = queryset.order_by(sort_by)
        
        serializer = self.get_serializer(queryset, many=True)
        return Response({
            'count': queryset.count(),
            'results': serializer.data
        })


class PlayerViewSet(viewsets.ModelViewSet):
    """
    ViewSet для работы с игроками.
    
    Примечание: В БД установлен триггер trg_check_team_player_limit,
    который проверяет, что в команде не может быть более 8 игроков.
    """
    queryset = Player.objects.all()
    serializer_class = PlayerSerializer

    def get_serializer_class(self):
        if self.action == 'retrieve':
            return PlayerDetailSerializer
        return PlayerSerializer

    def create(self, request, *args, **kwargs):
        """
        Создание игрока с проверкой лимита команды.
        Триггер БД trg_check_team_player_limit также проверит лимит в 8 игроков.
        """
        team_id = request.data.get('team')
        if team_id:
            # Проверка на клиенте для более дружелюбного сообщения об ошибке
            current_count = Player.objects.filter(team_id=team_id).count()
            if current_count >= 8:
                return Response(
                    {'error': 'В команде не может быть более 8 игроков'},
                    status=status.HTTP_400_BAD_REQUEST
                )
        
        try:
            return super().create(request, *args, **kwargs)
        except Exception as e:
            # Ловим ошибку от триггера БД
            error_message = str(e)
            if 'не может быть более 8 игроков' in error_message:
                return Response(
                    {'error': 'В команде не может быть более 8 игроков'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            return Response(
                {'error': error_message},
                status=status.HTTP_400_BAD_REQUEST
            )

    @action(detail=False, methods=['get'])
    def search(self, request):
        """Поиск игроков по имени"""
        query = request.query_params.get('q', '')
        if query:
            players = Player.objects.filter(player_full_name__icontains=query)
            serializer = self.get_serializer(players, many=True)
            return Response(serializer.data)
        return Response([])

    @action(detail=False, methods=['get'])
    def by_team(self, request):
        """Получить игроков по команде"""
        team_id = request.query_params.get('team_id')
        if team_id:
            players = Player.objects.filter(team_id=team_id)
            serializer = self.get_serializer(players, many=True)
            return Response(serializer.data)
        return Response([])

    @action(detail=True, methods=['get'])
    def team_name(self, request, pk=None):
        """Получить только название команды игрока"""
        player = self.get_object()
        return Response({
            'player_id': player.player_id,
            'player_name': player.player_full_name,
            'team_name': player.team.team_name,
            'team_id': player.team.team_id
        })

    def get_queryset(self):
        """
        Переопределяем queryset для поддержки фильтрации и сортировки
        """
        queryset = Player.objects.all()
        
        # Фильтрация по команде
        team_id = self.request.query_params.get('team_id')
        if team_id:
            queryset = queryset.filter(team_id=team_id)
        
        # Сортировка
        sort_by = self.request.query_params.get('sort_by', 'player_full_name')
        order = self.request.query_params.get('order', 'asc')
        
        # Валидация параметров сортировки
        valid_sort_fields = ['player_full_name', 'player_age', 'team__team_name']
        if sort_by not in valid_sort_fields:
            sort_by = 'player_full_name'
        
        # Применяем сортировку
        if order == 'desc':
            sort_by = f'-{sort_by}'
        
        queryset = queryset.order_by(sort_by)
        
        return queryset

    @action(detail=False, methods=['get'])
    def filtered(self, request):
        """
        Расширенная фильтрация игроков
        
        GET /api/players/filtered/
        Query params:
            - team_id: фильтр по ID команды
            - sort_by: поле для сортировки (player_full_name, player_age, team__team_name)
            - order: порядок сортировки (asc, desc)
        
        Примеры:
            GET /api/players/filtered/?sort_by=player_full_name&order=asc
            GET /api/players/filtered/?team_id=1&sort_by=player_age&order=desc
            GET /api/players/filtered/?sort_by=team__team_name&order=asc
        """
        queryset = Player.objects.all()
        
        # Фильтрация по команде
        team_id = request.query_params.get('team_id')
        if team_id:
            queryset = queryset.filter(team_id=team_id)
        
        # Сортировка
        sort_by = request.query_params.get('sort_by', 'player_full_name')
        order = request.query_params.get('order', 'asc')
        
        # Валидация параметров сортировки
        valid_sort_fields = {
            'name': 'player_full_name',
            'age': 'player_age',
            'team': 'team__team_name'
        }
        
        # Поддержка коротких имен
        if sort_by in valid_sort_fields:
            sort_by = valid_sort_fields[sort_by]
        elif sort_by not in ['player_full_name', 'player_age', 'team__team_name']:
            sort_by = 'player_full_name'
        
        # Применяем сортировку
        if order == 'desc':
            sort_by = f'-{sort_by}'
        
        queryset = queryset.order_by(sort_by)
        
        serializer = self.get_serializer(queryset, many=True)
        return Response({
            'count': queryset.count(),
            'results': serializer.data
        })


class CompetitionViewSet(viewsets.ModelViewSet):
    queryset = Competition.objects.all()
    serializer_class = CompetitionSerializer

    def get_serializer_class(self):
        if self.action == 'retrieve':
            return CompetitionDetailSerializer
        return CompetitionSerializer

    @action(detail=True, methods=['get'])
    def stages(self, request, pk=None):
        """Получить все этапы соревнования"""
        competition = self.get_object()
        stages = competition.stage_set.all()
        serializer = StageSerializer(stages, many=True)
        return Response(serializer.data)

    @action(detail=False, methods=['get'])
    def search(self, request):
        """Поиск соревнований по названию"""
        query = request.query_params.get('q', '')
        if query:
            competitions = Competition.objects.filter(competition_name__icontains=query)
            serializer = self.get_serializer(competitions, many=True)
            return Response(serializer.data)
        return Response([])

    @action(detail=True, methods=['get'])
    def teams(self, request, pk=None):
        """Получить все команды, участвующие в соревновании"""
        competition = self.get_object()
        
        # Получаем команды через игры в этапах соревнования
        teams = Team.objects.filter(
            Q(games_as_team_one__stage__competition=competition) |
            Q(games_as_team_two__stage__competition=competition)
        ).distinct()
        
        # Также добавляем команды из заявок
        application_teams = Team.objects.filter(
            coach__application__competition=competition
        ).distinct()
        
        # Объединяем результаты
        all_teams = (teams | application_teams).distinct()
        
        serializer = TeamSerializer(all_teams, many=True)
        return Response(serializer.data)

    @action(detail=True, methods=['get'])
    def games(self, request, pk=None):
        """Получить все игры соревнования"""
        competition = self.get_object()
        games = Game.objects.filter(stage__competition=competition).order_by('game_date_time_event')
        serializer = GameSerializer(games, many=True)
        return Response(serializer.data)

    @action(detail=True, methods=['get'])
    def applications(self, request, pk=None):
        """Получить все заявки на соревнование"""
        competition = self.get_object()
        applications = competition.application_set.all()
        serializer = ApplicationSerializer(applications, many=True)
        return Response(serializer.data)

    @action(detail=True, methods=['get'])
    def players(self, request, pk=None):
        """Получить всех игроков команд, участвующих в соревновании"""
        competition = self.get_object()
        
        # Получаем команды через игры
        teams_from_games = Team.objects.filter(
            Q(games_as_team_one__stage__competition=competition) |
            Q(games_as_team_two__stage__competition=competition)
        ).distinct()
        
        # Получаем команды из заявок
        teams_from_applications = Team.objects.filter(
            coach__application__competition=competition
        ).distinct()
        
        # Объединяем команды
        all_teams = (teams_from_games | teams_from_applications).distinct()
        
        # Получаем игроков этих команд
        players = Player.objects.filter(team__in=all_teams)
        serializer = PlayerSerializer(players, many=True)
        return Response(serializer.data)

    @action(detail=True, methods=['get'])
    def coaches(self, request, pk=None):
        """Получить всех тренеров команд, участвующих в соревновании"""
        competition = self.get_object()
        
        # Получаем команды через игры
        teams_from_games = Team.objects.filter(
            Q(games_as_team_one__stage__competition=competition) |
            Q(games_as_team_two__stage__competition=competition)
        ).distinct()
        
        # Получаем команды из заявок
        teams_from_applications = Team.objects.filter(
            coach__application__competition=competition
        ).distinct()
        
        # Объединяем команды
        all_teams = (teams_from_games | teams_from_applications).distinct()
        
        # Получаем тренеров этих команд
        coaches = Coach.objects.filter(team__in=all_teams)
        serializer = CoachSerializer(coaches, many=True)
        return Response(serializer.data)

    @action(detail=True, methods=['get'])
    def statistics(self, request, pk=None):
        """Получить всю статистику игр соревнования"""
        competition = self.get_object()
        games = Game.objects.filter(stage__competition=competition)
        statistics = Statistics.objects.filter(game__in=games)
        serializer = StatisticsSerializer(statistics, many=True)
        return Response(serializer.data)

    @action(detail=True, methods=['get'])
    def judges(self, request, pk=None):
        """Получить всех судей, работающих на соревновании"""
        competition = self.get_object()
        games = Game.objects.filter(stage__competition=competition)
        judging = Judging.objects.filter(game__in=games)
        judges = Judge.objects.filter(judging__in=judging).distinct()
        serializer = JudgeSerializer(judges, many=True)
        return Response(serializer.data)

    @action(detail=True, methods=['get'])
    def full_details(self, request, pk=None):
        """Получить полную информацию о соревновании со всеми связанными данными"""
        competition = self.get_object()
        
        # Основная информация о соревновании
        competition_serializer = CompetitionDetailSerializer(competition)
        
        # Этапы
        stages = competition.stage_set.all()
        stages_serializer = StageSerializer(stages, many=True)
        
        # Команды
        teams_from_games = Team.objects.filter(
            Q(games_as_team_one__stage__competition=competition) |
            Q(games_as_team_two__stage__competition=competition)
        ).distinct()
        teams_from_applications = Team.objects.filter(
            coach__application__competition=competition
        ).distinct()
        all_teams = (teams_from_games | teams_from_applications).distinct()
        teams_serializer = TeamSerializer(all_teams, many=True)
        
        # Игры
        games = Game.objects.filter(stage__competition=competition).order_by('game_date_time_event')
        games_serializer = GameSerializer(games, many=True)
        
        # Заявки
        applications = competition.application_set.all()
        applications_serializer = ApplicationSerializer(applications, many=True)
        
        return Response({
            'competition': competition_serializer.data,
            'stages': stages_serializer.data,
            'teams': teams_serializer.data,
            'games': games_serializer.data,
            'applications': applications_serializer.data,
            'summary': {
                'total_stages': stages.count(),
                'total_teams': all_teams.count(),
                'total_games': games.count(),
                'total_applications': applications.count()
            }
        })


class StageViewSet(viewsets.ModelViewSet):
    queryset = Stage.objects.all()
    serializer_class = StageSerializer

    def get_serializer_class(self):
        if self.action == 'retrieve':
            return StageDetailSerializer
        return StageSerializer

    @action(detail=True, methods=['get'])
    def games(self, request, pk=None):
        """Получить все игры этапа"""
        stage = self.get_object()
        games = stage.game_set.all()
        serializer = GameSerializer(games, many=True)
        return Response(serializer.data)


class GameViewSet(viewsets.ModelViewSet):
    """
    ViewSet для работы с играми.
    
    Примечание: В БД установлен триггер trigger_after_game_insert,
    который автоматически создает записи статистики для всех игроков
    обеих команд с нулевыми значениями при создании новой игры.
    
    Права доступа:
    - Чтение: все аутентифицированные пользователи
    - Создание/изменение/удаление: только администраторы
    """
    queryset = Game.objects.all()
    serializer_class = GameSerializer
    permission_classes = [CanManageGames]

    def get_serializer_class(self):
        if self.action == 'retrieve':
            return GameDetailSerializer
        return GameSerializer

    @action(detail=True, methods=['get'])
    def statistics(self, request, pk=None):
        """Получить статистику игры"""
        game = self.get_object()
        statistics = game.statistics_set.all()
        serializer = StatisticsSerializer(statistics, many=True)
        return Response(serializer.data)

    @action(detail=True, methods=['get'])
    def judges(self, request, pk=None):
        """Получить судей игры"""
        game = self.get_object()
        judging = game.judging_set.all()
        serializer = JudgingSerializer(judging, many=True)
        return Response(serializer.data)

    @action(detail=False, methods=['get'])
    def by_team(self, request):
        """Получить игры команды"""
        team_id = request.query_params.get('team_id')
        if team_id:
            games = Game.objects.filter(
                Q(team_one_id=team_id) | Q(team_two_id=team_id)
            )
            serializer = self.get_serializer(games, many=True)
            return Response(serializer.data)
        return Response([])

    @action(detail=False, methods=['get'])
    def upcoming(self, request):
        """Получить предстоящие игры"""
        from django.utils import timezone
        games = Game.objects.filter(
            game_date_time_event__gte=timezone.now().date()
        ).order_by('game_date_time_event')
        serializer = self.get_serializer(games, many=True)
        return Response(serializer.data)


class JudgeViewSet(viewsets.ModelViewSet):
    queryset = Judge.objects.all()
    serializer_class = JudgeSerializer

    def get_serializer_class(self):
        if self.action == 'retrieve':
            return JudgeDetailSerializer
        return JudgeSerializer

    @action(detail=False, methods=['get'])
    def search(self, request):
        """Поиск судей по имени"""
        query = request.query_params.get('q', '')
        if query:
            judges = Judge.objects.filter(judge_full_name__icontains=query)
            serializer = self.get_serializer(judges, many=True)
            return Response(serializer.data)
        return Response([])

    def get_queryset(self):
        """
        Переопределяем queryset для поддержки фильтрации и сортировки
        """
        queryset = Judge.objects.all()
        
        # Сортировка
        sort_by = self.request.query_params.get('sort_by', 'judge_full_name')
        order = self.request.query_params.get('order', 'asc')
        
        # Валидация параметров сортировки
        if sort_by == 'age':
            # Сортируем по дате рождения (обратный порядок для возраста)
            sort_by = 'judge_date_birth' if order == 'desc' else '-judge_date_birth'
        elif sort_by not in ['judge_full_name', 'age']:
            sort_by = 'judge_full_name'
            if order == 'desc':
                sort_by = f'-{sort_by}'
        else:
            if order == 'desc':
                sort_by = f'-{sort_by}'
        
        queryset = queryset.order_by(sort_by)
        
        return queryset

    @action(detail=False, methods=['get'])
    def filtered(self, request):
        """
        Расширенная фильтрация судей
        
        GET /api/judges/filtered/
        Query params:
            - sort_by: поле для сортировки (name, age)
            - order: порядок сортировки (asc, desc)
        
        Примеры:
            GET /api/judges/filtered/?sort_by=name&order=asc
            GET /api/judges/filtered/?sort_by=age&order=desc
        """
        queryset = Judge.objects.all()
        
        # Сортировка
        sort_by = request.query_params.get('sort_by', 'judge_full_name')
        order = request.query_params.get('order', 'asc')
        
        # Валидация параметров сортировки
        valid_sort_fields = {
            'name': 'judge_full_name',
            'age': 'judge_date_birth'
        }
        
        # Поддержка коротких имен
        if sort_by in valid_sort_fields:
            sort_by = valid_sort_fields[sort_by]
        elif sort_by not in ['judge_full_name', 'judge_date_birth']:
            sort_by = 'judge_full_name'
        
        # Применяем сортировку
        # Для возраста: desc = старые первыми (больший возраст), asc = молодые первыми
        if sort_by == 'judge_date_birth':
            # Для возраста: desc = по убыванию возраста (старые первыми), asc = по возрастанию (молодые первыми)
            sort_by = 'judge_date_birth' if order == 'desc' else '-judge_date_birth'
        else:
            if order == 'desc':
                sort_by = f'-{sort_by}'
        
        queryset = queryset.order_by(sort_by)
        
        serializer = self.get_serializer(queryset, many=True)
        
        # Вычисляем и добавляем возраст в ответ для судей
        today = timezone.now().date()
        results = []
        for judge in queryset:
            judge_data = serializer.to_representation(judge)
            # Вычисляем возраст
            birth_date = judge.judge_date_birth
            age = today.year - birth_date.year - ((today.month, today.day) < (birth_date.month, birth_date.day))
            judge_data['age'] = age
            results.append(judge_data)
        
        return Response({
            'count': queryset.count(),
            'results': results
        })


class JudgingViewSet(viewsets.ModelViewSet):
    """
    ViewSet для работы с судейством.
    
    ⚠️ ВАЖНО: Используйте endpoint assign_judge/ для назначения судей.
    Прямой POST на /api/judging/ отключен из-за составного ключа в БД.
    
    Доступна процедура assign_judge_to_game для назначения судьи на игру
    с автоматическими проверками на уровне БД.
    
    Права доступа:
    - Просмотр: все аутентифицированные пользователи
    - Назначение судей: только администраторы
    """
    queryset = Judging.objects.all()
    serializer_class = JudgingSerializer
    permission_classes = [IsAuthenticated]  # Базовая аутентификация
    http_method_names = ['get', 'post', 'delete', 'head', 'options']  # Разрешаем GET, POST и DELETE для actions
    
    def list(self, request, *args, **kwargs):
        """
        Получить список всех назначений судей.
        Используем raw SQL из-за отсутствия поля id в таблице.
        """
        with connection.cursor() as cursor:
            cursor.execute("""
                SELECT j.judge_id, j.game_id, 
                       jd.judge_full_name, 
                       g.game_date_time_event
                FROM judging j
                JOIN judge jd ON j.judge_id = jd.judge_id
                JOIN game g ON j.game_id = g.game_id
                ORDER BY g.game_date_time_event DESC
            """)
            columns = [col[0] for col in cursor.description]
            results = [dict(zip(columns, row)) for row in cursor.fetchall()]
        
        return Response(results)
    
    def create(self, request, *args, **kwargs):
        """
        Прямое создание через POST /api/judging/ отключено.
        Используйте POST /api/judging/assign_judge/
        """
        return Response(
            {
                'error': 'Прямое создание через POST /api/judging/ отключено из-за составного ключа в БД.',
                'solution': 'Используйте специальный endpoint для назначения судей',
                'correct_endpoint': '/api/judging/assign_judge/',
                'example': {
                    'method': 'POST',
                    'url': '/api/judging/assign_judge/',
                    'body': {
                        'game_id': 12,
                        'judge_id': 3
                    }
                }
            },
            status=status.HTTP_400_BAD_REQUEST
        )
    
    def update(self, request, *args, **kwargs):
        """Обновление отключено"""
        return Response(
            {'error': 'Обновление назначений судей не поддерживается. Удалите старое и создайте новое.'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    def partial_update(self, request, *args, **kwargs):
        """Частичное обновление отключено"""
        return self.update(request, *args, **kwargs)
    
    def destroy(self, request, *args, **kwargs):
        """
        Удаление назначения судьи отключено из-за составного ключа.
        """
        return Response(
            {'error': 'Удаление через API отключено из-за составного ключа в БД. Используйте SQL напрямую или админ-панель.'},
            status=status.HTTP_400_BAD_REQUEST
        )

    @action(detail=False, methods=['post'], permission_classes=[IsAdmin])
    def assign_judge(self, request):
        """
        Назначить судью на игру используя процедуру БД assign_judge_to_game.
        
        Доступ: только администраторы
        
        Процедура проверяет:
        - Существование игры
        - Существование судьи
        - Отсутствие дублирующего назначения
        
        POST /api/judging/assign_judge/
        Body: {
            "game_id": 1,
            "judge_id": 2
        }
        """
        game_id = request.data.get('game_id')
        judge_id = request.data.get('judge_id')
        
        if not game_id or not judge_id:
            return Response(
                {'error': 'Необходимо указать game_id и judge_id'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        try:
            with connection.cursor() as cursor:
                # Используем CALL для вызова процедуры (не SELECT)
                cursor.execute("CALL assign_judge_to_game(%s, %s)", [game_id, judge_id])
            
            # Процедура успешно выполнена
            # НЕ пытаемся получить запись через ORM из-за отсутствия поля id
            return Response({
                'message': f'Судья с ID {judge_id} успешно назначен на игру с ID {game_id}',
                'data': {
                    'judge_id': judge_id,
                    'game_id': game_id
                }
            }, status=status.HTTP_201_CREATED)
            
        except Exception as e:
            error_message = str(e)
            
            # Обработка специфичных ошибок от процедуры
            if 'не существует' in error_message:
                return Response(
                    {'error': error_message},
                    status=status.HTTP_404_NOT_FOUND
                )
            elif 'уже назначен' in error_message:
                return Response(
                    {'error': error_message},
                    status=status.HTTP_409_CONFLICT
                )
            else:
                return Response(
                    {'error': f'Ошибка при назначении судьи: {error_message}'},
                    status=status.HTTP_400_BAD_REQUEST
                )

    @action(detail=False, methods=['get'])
    def by_judge(self, request):
        """
        Получить игры судьи.
        Используем raw SQL из-за отсутствия поля id.
        """
        judge_id = request.query_params.get('judge_id')
        if not judge_id:
            return Response([])
        
        with connection.cursor() as cursor:
            cursor.execute("""
                SELECT j.judge_id, j.game_id, 
                       jd.judge_full_name, 
                       g.game_date_time_event,
                       g.game_place_event,
                       g.game_status
                FROM judging j
                JOIN judge jd ON j.judge_id = jd.judge_id
                JOIN game g ON j.game_id = g.game_id
                WHERE j.judge_id = %s
                ORDER BY g.game_date_time_event DESC
            """, [judge_id])
            columns = [col[0] for col in cursor.description]
            results = [dict(zip(columns, row)) for row in cursor.fetchall()]
        
        return Response(results)

    @action(detail=False, methods=['get'])
    def by_game(self, request):
        """
        Получить судей игры.
        Используем raw SQL из-за отсутствия поля id.
        """
        game_id = request.query_params.get('game_id')
        if not game_id:
            return Response([])
        
        with connection.cursor() as cursor:
            cursor.execute("""
                SELECT j.judge_id, j.game_id, 
                       jd.judge_full_name,
                       jd.judge_experience,
                       jd.judge_number_phone
                FROM judging j
                JOIN judge jd ON j.judge_id = jd.judge_id
                WHERE j.game_id = %s
            """, [game_id])
            columns = [col[0] for col in cursor.description]
            results = [dict(zip(columns, row)) for row in cursor.fetchall()]
        
        return Response(results)

    @action(detail=False, methods=['delete'], permission_classes=[IsAdmin])
    def remove_judge(self, request):
        """
        Удалить назначение судьи с игры.
        
        Доступ: только администраторы
        
        DELETE /api/judging/remove_judge/
        Body: {
            "game_id": 1,
            "judge_id": 2
        }
        """
        game_id = request.data.get('game_id')
        judge_id = request.data.get('judge_id')
        
        if not game_id or not judge_id:
            return Response(
                {'error': 'Необходимо указать game_id и judge_id'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        try:
            with connection.cursor() as cursor:
                # Проверяем существование назначения
                cursor.execute("""
                    SELECT 1 FROM judging 
                    WHERE judge_id = %s AND game_id = %s
                """, [judge_id, game_id])
                
                if not cursor.fetchone():
                    return Response(
                        {'error': f'Судья с ID {judge_id} не назначен на игру с ID {game_id}'},
                        status=status.HTTP_404_NOT_FOUND
                    )
                
                # Удаляем назначение
                cursor.execute("""
                    DELETE FROM judging 
                    WHERE judge_id = %s AND game_id = %s
                """, [judge_id, game_id])
            
            return Response({
                'message': f'Судья с ID {judge_id} успешно удален с игры с ID {game_id}',
                'data': {
                    'judge_id': judge_id,
                    'game_id': game_id
                }
            }, status=status.HTTP_200_OK)
            
        except Exception as e:
            return Response(
                {'error': f'Ошибка при удалении назначения: {str(e)}'},
                status=status.HTTP_400_BAD_REQUEST
            )

    @action(detail=False, methods=['get'])
    def available_judges(self, request):
        """
        Получить список судей, которые еще не назначены на конкретную игру.
        
        GET /api/judging/available_judges/?game_id=5
        """
        game_id = request.query_params.get('game_id')
        if not game_id:
            return Response(
                {'error': 'Необходимо указать game_id'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        try:
            with connection.cursor() as cursor:
                cursor.execute("""
                    SELECT jd.judge_id, jd.judge_full_name, jd.judge_experience,
                           jd.judge_gender, jd.judge_number_phone
                    FROM judge jd
                    WHERE jd.judge_id NOT IN (
                        SELECT j.judge_id 
                        FROM judging j 
                        WHERE j.game_id = %s
                    )
                    ORDER BY jd.judge_experience DESC
                """, [game_id])
                
                columns = [col[0] for col in cursor.description]
                results = [dict(zip(columns, row)) for row in cursor.fetchall()]
            
            return Response(results)
            
        except Exception as e:
            return Response(
                {'error': f'Ошибка при получении доступных судей: {str(e)}'},
                status=status.HTTP_400_BAD_REQUEST
            )

    @action(detail=False, methods=['get'])
    def statistics(self, request):
        """
        Получить статистику судейства.
        Показывает количество игр каждого судьи.
        
        GET /api/judging/statistics/
        Query params:
            - judge_id: фильтр по конкретному судье
        """
        judge_id = request.query_params.get('judge_id')
        
        try:
            with connection.cursor() as cursor:
                if judge_id:
                    # Статистика конкретного судьи
                    cursor.execute("""
                        SELECT jd.judge_id, jd.judge_full_name, 
                               jd.judge_experience,
                               COUNT(j.game_id) as total_games,
                               COUNT(CASE WHEN g.game_status = true THEN 1 END) as completed_games,
                               COUNT(CASE WHEN g.game_status = false THEN 1 END) as upcoming_games
                        FROM judge jd
                        LEFT JOIN judging j ON jd.judge_id = j.judge_id
                        LEFT JOIN game g ON j.game_id = g.game_id
                        WHERE jd.judge_id = %s
                        GROUP BY jd.judge_id, jd.judge_full_name, jd.judge_experience
                    """, [judge_id])
                else:
                    # Статистика всех судей
                    cursor.execute("""
                        SELECT jd.judge_id, jd.judge_full_name, 
                               jd.judge_experience,
                               COUNT(j.game_id) as total_games,
                               COUNT(CASE WHEN g.game_status = true THEN 1 END) as completed_games,
                               COUNT(CASE WHEN g.game_status = false THEN 1 END) as upcoming_games
                        FROM judge jd
                        LEFT JOIN judging j ON jd.judge_id = j.judge_id
                        LEFT JOIN game g ON j.game_id = g.game_id
                        GROUP BY jd.judge_id, jd.judge_full_name, jd.judge_experience
                        ORDER BY total_games DESC
                    """)
                
                columns = [col[0] for col in cursor.description]
                results = [dict(zip(columns, row)) for row in cursor.fetchall()]
            
            return Response(results)
            
        except Exception as e:
            return Response(
                {'error': f'Ошибка при получении статистики: {str(e)}'},
                status=status.HTTP_400_BAD_REQUEST
            )


class StatisticsViewSet(viewsets.ModelViewSet):
    """
    ViewSet для работы со статистикой.
    
    Права доступа:
    - Чтение: все аутентифицированные пользователи
    - Создание/изменение/удаление: администраторы и судьи
    """
    queryset = Statistics.objects.all()
    serializer_class = StatisticsSerializer
    permission_classes = [CanManageStatistics]

    @action(detail=False, methods=['get'])
    def by_player(self, request):
        """Получить статистику игрока"""
        player_id = request.query_params.get('player_id')
        if player_id:
            statistics = Statistics.objects.filter(player_id=player_id)
            serializer = self.get_serializer(statistics, many=True)
            return Response(serializer.data)
        return Response([])

    @action(detail=False, methods=['get'])
    def by_game(self, request):
        """Получить статистику игры"""
        game_id = request.query_params.get('game_id')
        if game_id:
            statistics = Statistics.objects.filter(game_id=game_id)
            serializer = self.get_serializer(statistics, many=True)
            return Response(serializer.data)
        return Response([])

    @action(detail=False, methods=['get'])
    def top_scorers(self, request):
        """Получить топ бомбардиров"""
        limit = int(request.query_params.get('limit', 10))
        top_scorers = Statistics.objects.order_by('-statistics_points')[:limit]
        serializer = self.get_serializer(top_scorers, many=True)
        return Response(serializer.data)


class ApplicationViewSet(viewsets.ModelViewSet):
    """
    ViewSet для работы с заявками.
    
    Права доступа:
    - Создание: тренеры и администраторы
    - Просмотр: все аутентифицированные пользователи
    - Изменение: администраторы и тренер-создатель заявки
    - Одобрение/отклонение: только администраторы
    """
    queryset = Application.objects.all()
    serializer_class = ApplicationSerializer
    permission_classes = [CanManageApplications]

    @action(detail=False, methods=['get'])
    def by_competition(self, request):
        """Получить заявки на соревнование"""
        competition_id = request.query_params.get('competition_id')
        if competition_id:
            applications = Application.objects.filter(competition_id=competition_id)
            serializer = self.get_serializer(applications, many=True)
            return Response(serializer.data)
        return Response([])

    @action(detail=False, methods=['get'])
    def by_coach(self, request):
        """Получить заявки тренера"""
        coach_id = request.query_params.get('coach_id')
        if coach_id:
            applications = Application.objects.filter(coach_id=coach_id)
            serializer = self.get_serializer(applications, many=True)
            return Response(serializer.data)
        return Response([])

    @action(detail=False, methods=['get'])
    def by_status(self, request):
        """Получить заявки по статусу"""
        status = request.query_params.get('status')
        if status:
            applications = Application.objects.filter(application_status=status)
            serializer = self.get_serializer(applications, many=True)
            return Response(serializer.data)
        return Response([])

    @action(detail=True, methods=['post'])
    def approve(self, request, pk=None):
        """Одобрить заявку"""
        application = self.get_object()
        application.application_status = 'approved'
        application.save()
        serializer = self.get_serializer(application)
        return Response(serializer.data)

    @action(detail=True, methods=['post'])
    def reject(self, request, pk=None):
        """Отклонить заявку"""
        application = self.get_object()
        application.application_status = 'rejected'
        application.save()
        serializer = self.get_serializer(application)
        return Response(serializer.data)
