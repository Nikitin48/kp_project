from django.urls import path, include
from rest_framework.routers import DefaultRouter
from rest_framework_simplejwt.views import TokenRefreshView
from .views import (
    TeamViewSet, CoachViewSet, PlayerViewSet, CompetitionViewSet,
    StageViewSet, GameViewSet, JudgeViewSet, JudgingViewSet,
    StatisticsViewSet, ApplicationViewSet,
    register, login, logout, get_profile, update_profile, change_password,
    list_users, get_user_detail, change_user_role
)

router = DefaultRouter()
router.register(r'teams', TeamViewSet)
router.register(r'coaches', CoachViewSet)
router.register(r'players', PlayerViewSet)
router.register(r'competitions', CompetitionViewSet)
router.register(r'stages', StageViewSet)
router.register(r'games', GameViewSet)
router.register(r'judges', JudgeViewSet)
router.register(r'judging', JudgingViewSet)
router.register(r'statistics', StatisticsViewSet)
router.register(r'applications', ApplicationViewSet)

urlpatterns = [
    # Authentication endpoints
    path('auth/register/', register, name='register'),
    path('auth/login/', login, name='login'),
    path('auth/logout/', logout, name='logout'),
    path('auth/token/refresh/', TokenRefreshView.as_view(), name='token_refresh'),
    path('auth/profile/', get_profile, name='profile'),
    path('auth/profile/update/', update_profile, name='profile_update'),
    path('auth/change-password/', change_password, name='change_password'),
    
    # User management endpoints (admin only)
    path('auth/users/', list_users, name='list_users'),
    path('auth/users/<int:user_id>/', get_user_detail, name='user_detail'),
    path('auth/users/<int:user_id>/change-role/', change_user_role, name='change_user_role'),
    
    # API routes
    path('', include(router.urls)),
]
