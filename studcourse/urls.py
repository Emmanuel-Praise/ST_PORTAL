# studcourse/urls.py
from django.urls import path
from . import views

urlpatterns = [
    path('courses/', views.get_student_courses, name='student-courses'),
    path('courses/<int:course_id>/', views.get_course_detail, name='course-detail'),
    path('courses/<int:course_id>/assignments/', views.get_course_assignments, name='course-assignments'),
    path('courses/<int:course_id>/attendance/', views.get_course_attendance, name='course-attendance'),
    path('courses/<int:course_id>/attendance/stats/', views.get_attendance_stats, name='attendance-stats'),
    path('assignments/<int:assignment_id>/', views.get_assignment_detail, name='assignment-detail'),
    path('assignments/<int:assignment_id>/submit/', views.submit_assignment, name='submit-assignment'),
    path('search/', views.search_courses, name='search-courses'),
    path('status/', views.api_status, name='api-status'),
    path('courses/<int:course_id>/ca-marks/', views.get_course_ca_marks, name='course-ca-marks'),
     path('courses/<int:course_id>/resources/', views.get_course_resources, name='course-resources'),
    path('resources/<int:resource_id>/download/', views.download_resource, name='download-resource'),
    
]