# assignments/urls.py
from django.urls import path
from . import views

urlpatterns = [
    # Assignments
    path('course/<int:course_id>/', views.get_course_assignments, name='course-assignments'),
    path('create/<int:course_id>/<str:teacher_id>/', views.create_assignment, name='create-assignment'),
    path('<int:assignment_id>/', views.get_assignment_detail, name='assignment-detail'),
    path('<int:assignment_id>/update/<str:teacher_id>/', views.update_assignment, name='update-assignment'),
    path('<int:assignment_id>/delete/<str:teacher_id>/', views.delete_assignment, name='delete-assignment'),
    
    # Submissions
    path('<int:assignment_id>/submissions/<str:teacher_id>/', views.get_assignment_submissions, name='assignment-submissions'),
    path('submission/<int:submission_id>/grade/<str:teacher_id>/', views.grade_submission, name='grade-submission'),


    path('teacher/<str:teacher_id>/', views.get_teacher_assignments, name='get_teacher_assignments'),


]



