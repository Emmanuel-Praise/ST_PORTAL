# catuc_social/urls.py
from django.urls import path, include
from . import views
from rest_framework.routers import DefaultRouter
from .views import PostViewSet, UserSocialViewSet

router = DefaultRouter()
router.register(r'posts', PostViewSet, basename='post')
router.register(r'users', UserSocialViewSet, basename='user-social')

urlpatterns = [
    path('', include(router.urls)),
    path('test-cloudinary/', views.test_cloudinary, name='test-cloudinary'),
]








# /api/core/debug/departments/