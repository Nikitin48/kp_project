from django.contrib import admin
from django.contrib.auth.admin import UserAdmin as BaseUserAdmin
from .models import (
    User, Team, Coach, Player, Competition, Stage, Game, 
    Judge, Judging, Statistics, Application
)


@admin.register(User)
class UserAdmin(BaseUserAdmin):
    list_display = ('username', 'email', 'first_name', 'last_name', 'role', 'is_staff')
    list_filter = ('role', 'is_staff', 'is_superuser', 'is_active')
    search_fields = ('username', 'first_name', 'last_name', 'email')
    ordering = ('username',)
    
    fieldsets = BaseUserAdmin.fieldsets + (
        ('Дополнительная информация', {'fields': ('role',)}),
    )
    
    add_fieldsets = BaseUserAdmin.add_fieldsets + (
        ('Дополнительная информация', {'fields': ('role', 'email', 'first_name', 'last_name')}),
    )


@admin.register(Team)
class TeamAdmin(admin.ModelAdmin):
    list_display = ('team_id', 'team_name', 'team_city')
    list_filter = ('team_city',)
    search_fields = ('team_name', 'team_city')


@admin.register(Coach)
class CoachAdmin(admin.ModelAdmin):
    list_display = ('coach_id', 'coach_full_name', 'team', 'coach_age', 'coach_gender')
    list_filter = ('coach_gender', 'team')
    search_fields = ('coach_full_name',)


@admin.register(Player)
class PlayerAdmin(admin.ModelAdmin):
    list_display = ('player_id', 'player_full_name', 'team', 'player_age', 'player_gender')
    list_filter = ('player_gender', 'team')
    search_fields = ('player_full_name',)


@admin.register(Competition)
class CompetitionAdmin(admin.ModelAdmin):
    list_display = ('competition_id', 'competition_name', 'competiiton_date_begin', 'competiiton_date_end')
    list_filter = ('competiiton_date_begin',)
    search_fields = ('competition_name',)


@admin.register(Stage)
class StageAdmin(admin.ModelAdmin):
    list_display = ('stage_id', 'stage_name', 'competition', 'stage_type', 'stage_group')
    list_filter = ('stage_type', 'competition')
    search_fields = ('stage_name',)


@admin.register(Game)
class GameAdmin(admin.ModelAdmin):
    list_display = ('game_id', 'team_one', 'team_two', 'stage', 'game_date_time_event', 'game_status')
    list_filter = ('game_status', 'game_date_time_event', 'stage')
    search_fields = ('game_place_event',)


@admin.register(Judge)
class JudgeAdmin(admin.ModelAdmin):
    list_display = ('judge_id', 'judge_full_name', 'judge_gender', 'judge_experience')
    list_filter = ('judge_gender', 'judge_experience')
    search_fields = ('judge_full_name',)


@admin.register(Judging)
class JudgingAdmin(admin.ModelAdmin):
    list_display = ('judge', 'game')
    list_filter = ('judge',)


@admin.register(Statistics)
class StatisticsAdmin(admin.ModelAdmin):
    list_display = ('player', 'game', 'statistics_points', 'statistics_rebounds', 'statistics_assists')
    list_filter = ('game',)
    search_fields = ('player__player_full_name',)


@admin.register(Application)
class ApplicationAdmin(admin.ModelAdmin):
    list_display = ('application_id', 'coach', 'competition', 'application_status')
    list_filter = ('application_status', 'competition')
    search_fields = ('coach__coach_full_name',)
