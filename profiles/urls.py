# profiles/urls.py - SIMPLE VERSION
from django.urls import path
from . import views

urlpatterns = [
    path('teacher/<str:teacher_id>/profile/', views.get_teacher_profile, name='get-teacher-profile'),
    path('teacher/<str:teacher_id>/update/', views.update_teacher_profile, name='update-teacher-profile'),
    path('teacher/<str:teacher_id>/photo/', views.upload_profile_photo, name='upload-profile-photo'),
    path('teacher/<str:teacher_id>/courses/', views.get_teacher_courses, name='get-teacher-courses'),
    path('teacher/<str:teacher_id>/schedule/', views.get_teacher_schedule, name='get-teacher-schedule'),
    path('teacher/<str:teacher_id>/schedule/<str:day>/', views.get_teacher_schedule_by_day, name='get-teacher-schedule-by-day'),
    path('test/', views.test_profiles_api, name='test-profiles-api'),


    path('student/<str:matricule>/profile/', views.get_student_profile, name='get-student-profile'),
    path('student/<str:matricule>/update/', views.update_student_profile, name='update-student-profile'),
    path('student/<str:matricule>/photo/', views.upload_student_profile_photo, name='upload-student-profile-photo'),
    path('student/<str:matricule>/change-password/', views.change_student_password, name='change-student-password'),
    path('student/<str:matricule>/save-photo/', views.save_student_photo, name='save-student-photo'),
    path('student/<str:matricule>/check-photo/', views.check_student_photo, name='check-student-photo'),

]