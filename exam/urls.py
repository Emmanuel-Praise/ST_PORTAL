# exam/urls.py - SIMPLE VERSION
from django.urls import path
from . import views

urlpatterns = [
    # CA endpoints
    path('cas/', views.get_cas, name='get_cas'),
    path('cas/create/', views.create_ca, name='create_ca'),
    path('cas/<int:ca_id>/delete/', views.delete_ca, name='delete_ca'),
    path('cas/<int:ca_id>/students/', views.get_ca_students, name='get_ca_students'),
    path('cas/<int:ca_id>/marks/save/', views.save_ca_marks, name='save_ca_marks'),
    
    # Exam endpoints
    path('exams/', views.get_exams, name='get_exams'),
    path('exams/create/', views.create_exam, name='create_exam'),
    path('exams/<int:exam_id>/', views.get_exam_details, name='get_exam_details'),
    path('exams/<int:exam_id>/students/', views.get_exam_students, name='get_exam_students'),
    path('exams/<int:exam_id>/questions/<int:question_id>/marks/save/', views.save_exam_question_marks, name='save_exam_question_marks'),
    path('exams/<int:exam_id>/submit/', views.submit_exam, name='submit_exam'),
    
    # Utility endpoints
    path('courses/<int:course_id>/students/', views.get_course_students, name='get_course_students'),
    path('test/', views.test_api, name='test_api'),
]