from django.db import models
from django.contrib.auth.models import AbstractUser


class User(AbstractUser):
    """Кастомная модель пользователя с ролями"""
    ROLE_CHOICES = [
        ('admin', 'Администратор'),
        ('coach', 'Тренер'),
        ('player', 'Игрок'),
        ('judge', 'Судья'),
    ]
    
    role = models.CharField(max_length=10, choices=ROLE_CHOICES, default='player')
    
    class Meta:
        db_table = 'users'
        verbose_name = 'Пользователь'
        verbose_name_plural = 'Пользователи'
    
    def __str__(self):
        return f"{self.username} ({self.get_role_display()})"
    
    @property
    def is_admin(self):
        return self.role == 'admin' or self.is_superuser
    
    @property
    def is_coach(self):
        return self.role == 'coach'
    
    @property
    def is_player(self):
        return self.role == 'player'
    
    @property
    def is_judge(self):
        return self.role == 'judge'


class Team(models.Model):
    team_id = models.AutoField(primary_key=True)
    team_name = models.CharField(max_length=30)
    team_city = models.CharField(max_length=20)
    team_logo = models.CharField(max_length=255, blank=True, null=True)

    class Meta:
        db_table = 'team'
        verbose_name = 'Команда'
        verbose_name_plural = 'Команды'

    def __str__(self):
        return self.team_name


class Coach(models.Model):
    coach_id = models.AutoField(primary_key=True)
    user = models.OneToOneField(User, on_delete=models.CASCADE, null=True, blank=True, related_name='coach_profile')
    team = models.ForeignKey(Team, on_delete=models.CASCADE, db_column='team_id')
    coach_full_name = models.CharField(max_length=50)
    coach_age = models.SmallIntegerField()
    coach_gender = models.CharField(max_length=2)
    coach_number_phone = models.CharField(max_length=30)

    class Meta:
        db_table = 'coach'
        verbose_name = 'Тренер'
        verbose_name_plural = 'Тренеры'

    def __str__(self):
        return self.coach_full_name


class Player(models.Model):
    player_id = models.AutoField(primary_key=True)
    user = models.OneToOneField(User, on_delete=models.CASCADE, null=True, blank=True, related_name='player_profile')
    team = models.ForeignKey(Team, on_delete=models.CASCADE, db_column='team_id')
    player_full_name = models.CharField(max_length=50)
    player_age = models.SmallIntegerField()
    player_weight = models.SmallIntegerField()
    player_gender = models.CharField(max_length=2)
    player_number_phone = models.CharField(max_length=30)
    player_date_of_birth = models.DateField()
    player_height = models.SmallIntegerField()

    class Meta:
        db_table = 'player'
        verbose_name = 'Игрок'
        verbose_name_plural = 'Игроки'

    def __str__(self):
        return self.player_full_name


class Competition(models.Model):
    competition_id = models.AutoField(primary_key=True)
    competition_name = models.CharField(max_length=25)
    competiiton_date_begin = models.DateField(blank=True, null=True)
    competiiton_date_end = models.DateField(blank=True, null=True)
    competition_place = models.CharField(max_length=50, blank=True, null=True)

    class Meta:
        db_table = 'competition'
        verbose_name = 'Соревнование'
        verbose_name_plural = 'Соревнования'

    def __str__(self):
        return self.competition_name


class Stage(models.Model):
    stage_id = models.AutoField(primary_key=True)
    competition = models.ForeignKey(Competition, on_delete=models.CASCADE, db_column='competition_id')
    stage_name = models.CharField(max_length=20)
    stage_type = models.CharField(max_length=20)
    stage_group = models.CharField(max_length=3, blank=True, null=True)

    class Meta:
        db_table = 'stage'
        verbose_name = 'Этап'
        verbose_name_plural = 'Этапы'

    def __str__(self):
        return f"{self.stage_name} - {self.competition.competition_name}"


class Game(models.Model):
    game_id = models.AutoField(primary_key=True)
    team_one = models.ForeignKey(Team, on_delete=models.CASCADE, related_name='games_as_team_one', db_column='team_id_one', blank=True, null=True)
    team_two = models.ForeignKey(Team, on_delete=models.CASCADE, related_name='games_as_team_two', db_column='team_id_two', blank=True, null=True)
    stage = models.ForeignKey(Stage, on_delete=models.CASCADE, db_column='stage_id')
    game_date_time_event = models.DateField()
    game_place_event = models.CharField(max_length=50)
    game_status = models.BooleanField()
    game_winner = models.IntegerField(blank=True, null=True)

    class Meta:
        db_table = 'game'
        verbose_name = 'Игра'
        verbose_name_plural = 'Игры'

    def __str__(self):
        return f"{self.team_one} vs {self.team_two} - {self.game_date_time_event}"


class Judge(models.Model):
    judge_id = models.AutoField(primary_key=True)
    user = models.OneToOneField(User, on_delete=models.CASCADE, null=True, blank=True, related_name='judge_profile')
    judge_full_name = models.CharField(max_length=50)
    judge_date_birth = models.DateField()
    judge_gender = models.CharField(max_length=2)
    judge_number_phone = models.CharField(max_length=30)
    judge_experience = models.SmallIntegerField()

    class Meta:
        db_table = 'judge'
        verbose_name = 'Судья'
        verbose_name_plural = 'Судьи'

    def __str__(self):
        return self.judge_full_name


class Judging(models.Model):
    judge = models.ForeignKey(Judge, on_delete=models.CASCADE, db_column='judge_id')
    game = models.ForeignKey(Game, on_delete=models.CASCADE, db_column='game_id')

    class Meta:
        db_table = 'judging'
        unique_together = (('judge', 'game'),)
        managed = False  # Таблица управляется вручную, имеет составной первичный ключ (judge_id, game_id)
        verbose_name = 'Судейство'
        verbose_name_plural = 'Судейство'

    def __str__(self):
        return f"{self.judge} - {self.game}"


class Statistics(models.Model):
    # Суррогатный ключ id для Django ORM (автогенерируется в БД)
    # Уникальность по (player_id, game_id) обеспечивается индексом БД
    player = models.ForeignKey(Player, on_delete=models.CASCADE, db_column='player_id')
    game = models.ForeignKey(Game, on_delete=models.CASCADE, db_column='game_id')
    statistics_points = models.IntegerField()
    statistics_rebounds = models.IntegerField()
    statistics_assists = models.IntegerField()
    statistics_blocks = models.IntegerField()
    statistics_steals = models.IntegerField()
    statistics_fouls = models.IntegerField()

    class Meta:
        db_table = 'statistics'
        unique_together = (('player', 'game'),)
        managed = False  # Таблица управляется вручную
        verbose_name = 'Статистика'
        verbose_name_plural = 'Статистика'

    def __str__(self):
        return f"{self.player} - {self.game} ({self.statistics_points} очков)"


class Application(models.Model):
    APPLICATION_STATUS_CHOICES = [
        ('pending', 'Ожидает'),
        ('approved', 'Одобрена'),
        ('rejected', 'Отклонена'),
    ]

    application_id = models.AutoField(primary_key=True)
    competition = models.ForeignKey(Competition, on_delete=models.CASCADE, db_column='competition_id', blank=True, null=True)
    coach = models.ForeignKey(Coach, on_delete=models.CASCADE, db_column='coach_id')
    application_status = models.CharField(max_length=20, choices=APPLICATION_STATUS_CHOICES)
    application_data = models.CharField(max_length=255)

    class Meta:
        db_table = 'application'
        verbose_name = 'Заявка'
        verbose_name_plural = 'Заявки'

    def __str__(self):
        return f"Заявка {self.coach} на {self.competition}"
