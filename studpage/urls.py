# studpage/urls.py
from django.urls import path
from . import views

urlpatterns = [
    path('dashboard/', views.get_dashboard_data, name='dashboard_data'),
    path('reports/', views.get_student_reports, name='student_reports'),
    path('reports/create/', views.create_report, name='create_report'),
    path('reports/courses/', views.get_courses_for_report, name='report_courses'),
    path('timetable/', views.get_timetable, name='student_timetable'),
       # Notification URLs
    path('notifications/', views.get_student_notifications, name='student_notifications'),
    path('notifications/assignments/', views.get_assignment_notifications, name='assignment_notifications'),
    path('notifications/<int:notification_id>/read/', views.mark_notification_read, name='mark_notification_read'),
    path('notifications/mark-all-read/', views.mark_all_notifications_read, name='mark_all_notifications_read'),
    path('assignments/<int:assignment_id>/mark-completed/', views.mark_assignment_completed, name='mark_assignment_completed'),
    path('notifications/<int:notification_id>/delete/', views.delete_notification, name='delete_notification'),

]