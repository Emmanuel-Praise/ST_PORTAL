from django.urls import path

from . import views

urlpatterns = [
    # Profile and dashboard
    path('profile/<str:teacher_id>/', views.get_teacher_profile, name='teacher-profile'),
    path('dashboard/<str:teacher_id>/', views.get_teacher_dashboard, name='teacher-dashboard'),
    
    # Courses
    path('courses/<str:teacher_id>/', views.get_teacher_courses, name='teacher-courses'),
    
    # Activities
    path('activities/<str:teacher_id>/', views.get_teacher_activities, name='teacher-activities'),
    path('activities/<str:teacher_id>/create-api/', views.create_teacher_activity_api, name='create-teacher-activity-api'),
    path('activities/<str:teacher_id>/delete/<int:activity_id>/', 
         views.delete_teacher_activity, 
         name='delete-teacher-activity'),
    
    # Announcements
    path('announcements/<str:teacher_id>/', views.get_teacher_announcements, name='teacher-announcements'),
    path('notifications/<str:teacher_id>/', views.get_teacher_notifications, name='teacher-notifications'),
    path('my-announcements/<str:teacher_id>/', views.get_teacher_full_announcements, name='teacher-full-announcements'),
    path('all-activities/<str:teacher_id>/', views.get_teacher_all_activities, name='teacher-all-activities'),
    path('all-courses/<str:teacher_id>/', views.get_teacher_all_courses, name='teacher-all-courses'),
    # Debug/List endpoints
    path('list/', views.list_all_teachers, name='list-teachers'),
    # Add these to teachers/urls.py
path('courses-list/<str:teacher_id>/', views.get_teacher_courses_list, name='teacher-courses-list'),
path('course-details/<int:course_id>/', views.get_course_details, name='course-details'),
]