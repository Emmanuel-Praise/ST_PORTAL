# resources/urls.py - USE SAME PATTERN AS ASSIGNMENTS
from django.urls import path
from . import views

urlpatterns = [
    path('course/<int:course_id>/', views.get_course_resources, name='course-resources'),
    path('create/<int:course_id>/<str:teacher_id>/', views.create_resource, name='create-resource'),  # str:teacher_id
    path('create/video/<int:course_id>/<str:teacher_id>/', views.create_video_resource, name='create-video-resource'),  # str:teacher_id
    path('<int:resource_id>/', views.get_resource_detail, name='resource-detail'),
    path('<int:resource_id>/delete/<str:teacher_id>/', views.delete_resource, name='delete-resource'),  # str:teacher_id
]