# core/urls.py
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from . import views

router = DefaultRouter()
router.register(r'faculties', views.FacultyViewSet)
router.register(r'departments', views.DepartmentViewSet)

urlpatterns = [
    path('', include(router.urls)),
    # Debug endpoints
    path('debug/faculties/', views.debug_faculties, name='debug_faculties'),
    path('debug/departments/', views.debug_departments, name='debug_departments'),
]