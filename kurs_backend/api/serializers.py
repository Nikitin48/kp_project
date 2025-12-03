from rest_framework import serializers
from django.contrib.auth import get_user_model
from .models import (
    Team, Coach, Player, Competition, Stage, Game, 
    Judge, Judging, Statistics, Application
)

User = get_user_model()


class TeamSerializer(serializers.ModelSerializer):
    class Meta:
        model = Team
        fields = '__all__'


class CoachSerializer(serializers.ModelSerializer):
    team_name = serializers.CharField(source='team.team_name', read_only=True)
    
    class Meta:
        model = Coach
        fields = '__all__'


class PlayerSerializer(serializers.ModelSerializer):
    team_name = serializers.CharField(source='team.team_name', read_only=True)
    
    class Meta:
        model = Player
        fields = '__all__'


class CompetitionSerializer(serializers.ModelSerializer):
    class Meta:
        model = Competition
        fields = '__all__'


class StageSerializer(serializers.ModelSerializer):
    competition_name = serializers.CharField(source='competition.competition_name', read_only=True)
    
    class Meta:
        model = Stage
        fields = '__all__'


class GameSerializer(serializers.ModelSerializer):
    team_one_name = serializers.CharField(source='team_one.team_name', read_only=True)
    team_two_name = serializers.CharField(source='team_two.team_name', read_only=True)
    stage_name = serializers.CharField(source='stage.stage_name', read_only=True)
    
    class Meta:
        model = Game
        fields = '__all__'


class JudgeSerializer(serializers.ModelSerializer):
    class Meta:
        model = Judge
        fields = '__all__'


class JudgingSerializer(serializers.ModelSerializer):
    judge_name = serializers.CharField(source='judge.judge_full_name', read_only=True)
    game_info = serializers.CharField(source='game.__str__', read_only=True)
    
    class Meta:
        model = Judging
        fields = '__all__'


class StatisticsSerializer(serializers.ModelSerializer):
    player_name = serializers.CharField(source='player.player_full_name', read_only=True)
    game_info = serializers.CharField(source='game.__str__', read_only=True)
    
    class Meta:
        model = Statistics
        fields = '__all__'


class ApplicationSerializer(serializers.ModelSerializer):
    coach_name = serializers.CharField(source='coach.coach_full_name', read_only=True)
    competition_name = serializers.CharField(source='competition.competition_name', read_only=True)
    
    class Meta:
        model = Application
        fields = '__all__'


# Детальные сериализаторы с вложенными объектами
class TeamDetailSerializer(serializers.ModelSerializer):
    coaches = CoachSerializer(many=True, read_only=True)
    players = PlayerSerializer(many=True, read_only=True)
    
    class Meta:
        model = Team
        fields = '__all__'


class CompetitionDetailSerializer(serializers.ModelSerializer):
    stages = StageSerializer(many=True, read_only=True)
    applications = ApplicationSerializer(many=True, read_only=True)
    
    class Meta:
        model = Competition
        fields = '__all__'


class StageDetailSerializer(serializers.ModelSerializer):
    competition_name = serializers.CharField(source='competition.competition_name', read_only=True)
    games = GameSerializer(many=True, read_only=True)
    
    class Meta:
        model = Stage
        fields = '__all__'


class GameDetailSerializer(serializers.ModelSerializer):
    team_one_name = serializers.CharField(source='team_one.team_name', read_only=True)
    team_two_name = serializers.CharField(source='team_two.team_name', read_only=True)
    stage_name = serializers.CharField(source='stage.stage_name', read_only=True)
    judging = JudgingSerializer(many=True, read_only=True)
    statistics = StatisticsSerializer(many=True, read_only=True)
    
    class Meta:
        model = Game
        fields = '__all__'


class PlayerDetailSerializer(serializers.ModelSerializer):
    team_name = serializers.CharField(source='team.team_name', read_only=True)
    statistics = StatisticsSerializer(many=True, read_only=True)
    
    class Meta:
        model = Player
        fields = '__all__'


class JudgeDetailSerializer(serializers.ModelSerializer):
    judging = JudgingSerializer(many=True, read_only=True)
    
    class Meta:
        model = Judge
        fields = '__all__'


# User Authentication Serializers

class UserSerializer(serializers.ModelSerializer):
    """Сериализатор для отображения информации о пользователе"""
    class Meta:
        model = User
        fields = ['id', 'username', 'email', 'first_name', 'last_name', 'role']
        read_only_fields = ['id', 'role']  # role теперь только для чтения


class UserRegistrationSerializer(serializers.ModelSerializer):
    """Сериализатор для регистрации нового пользователя"""
    password = serializers.CharField(write_only=True, min_length=8, style={'input_type': 'password'})
    password_confirm = serializers.CharField(write_only=True, min_length=8, style={'input_type': 'password'})
    
    class Meta:
        model = User
        fields = ['username', 'email', 'password', 'password_confirm', 'first_name', 'last_name', 'role']
    
    def validate(self, attrs):
        if attrs['password'] != attrs['password_confirm']:
            raise serializers.ValidationError({"password": "Пароли не совпадают"})
        return attrs
    
    def create(self, validated_data):
        validated_data.pop('password_confirm')
        user = User.objects.create_user(
            username=validated_data['username'],
            email=validated_data.get('email', ''),
            password=validated_data['password'],
            first_name=validated_data.get('first_name', ''),
            last_name=validated_data.get('last_name', ''),
            role=validated_data.get('role', 'player')
        )
        return user


class UserProfileSerializer(serializers.ModelSerializer):
    """Сериализатор профиля пользователя с дополнительной информацией"""
    coach_profile = CoachSerializer(read_only=True)
    player_profile = PlayerSerializer(read_only=True)
    judge_profile = JudgeSerializer(read_only=True)
    
    class Meta:
        model = User
        fields = [
            'id', 'username', 'email', 'first_name', 'last_name', 'role',
            'coach_profile', 'player_profile', 'judge_profile',
            'is_admin', 'is_coach', 'is_player', 'is_judge'
        ]
        read_only_fields = ['id', 'username', 'is_admin', 'is_coach', 'is_player', 'is_judge']


class ChangePasswordSerializer(serializers.Serializer):
    """Сериализатор для смены пароля"""
    old_password = serializers.CharField(required=True, write_only=True)
    new_password = serializers.CharField(required=True, write_only=True, min_length=8)
    new_password_confirm = serializers.CharField(required=True, write_only=True, min_length=8)
    
    def validate(self, attrs):
        if attrs['new_password'] != attrs['new_password_confirm']:
            raise serializers.ValidationError({"new_password": "Пароли не совпадают"})
        return attrs
