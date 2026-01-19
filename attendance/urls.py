# attendance/urls.py
from django.urls import path
from . import views

urlpatterns = [
    # Student data
    path('course/<int:course_id>/students/', views.get_course_students_by_department, name='course-students'),
    
    # Attendance records
    path('course/<int:course_id>/records/', views.get_attendance_records, name='attendance-records'),
    path('create/<int:course_id>/<str:teacher_id>/', views.create_attendance, name='create-attendance'),
    path('record/<int:record_id>/', views.get_attendance_details, name='attendance-details'),
    path('summary/<int:course_id>/', views.get_attendance_summary, name='attendance-summary'),
]