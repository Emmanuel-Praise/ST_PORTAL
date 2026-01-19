from django.urls import path, include
from rest_framework.routers import DefaultRouter
from . import views

# router = DefaultRouter()
# router.register(r'course-chats', views.CourseChatViewSet, basename='course-chat')
# router.register(r'announcements', views.CourseAnnouncementViewSet, basename='announcement')
# router.register(r'materials', views.CourseMaterialViewSet, basename='material')

urlpatterns = [
    # path('', include(router.urls)),
]