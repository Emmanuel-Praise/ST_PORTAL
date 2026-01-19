# registrar/urls.py
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from . import views

router = DefaultRouter()
router.register(r'students', views.StudentViewSet)
router.register(r'teachers', views.TeacherViewSet)
router.register(r'deans', views.DeanViewSet)

urlpatterns = [
    path('', include(router.urls)),
    
    path('students/bulk_level_update/', views.bulk_level_update, name='bulk_level_update'),
]