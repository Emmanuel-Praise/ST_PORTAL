# dean_api/urls.py - UPDATED WITH AUTHENTICATED ENDPOINTS
from django.urls import path
from . import views

urlpatterns = [
    # ✅ AUTHENTICATED ENDPOINTS (use these in your Flutter app)
    # path('me/profile/', views.get_current_dean_profile, name='current-dean-profile'),
    # path('me/dashboard/', views.get_current_dean_dashboard, name='current-dean-dashboard'),
    
    # ✅ OTHER AUTHENTICATED ENDPOINTS
    path('faculty/<int:faculty_id>/students/', views.get_faculty_students, name='faculty-students'),
    path('faculty/<int:faculty_id>/teachers/', views.get_faculty_teachers, name='faculty-teachers'),
    path('faculty/<int:faculty_id>/announcements/', views.get_faculty_announcements, name='faculty-announcements'),
    path('faculty/<int:faculty_id>/departments/', views.get_faculty_departments, name='faculty-departments'),
    path('student/<str:matricule>/', views.get_student_by_matricule, name='student-by-matricule'),
    path('teacher/<str:teacher_id>/', views.get_teacher_by_id, name='teacher-by-id'),
    
    # 🔧 PUBLIC TEST ENDPOINTS (keep for debugging)
    path('dean/<str:dean_id>/', views.get_dean_profile, name='dean-profile'),
    path('dean/<str:dean_id>/dashboard/', views.get_dean_dashboard, name='dean-dashboard'),
    
    # 🔧 DEBUG ENDPOINTS
    path('deans/all/', views.list_all_deans, name='all-deans'),
   # In dean_api/urls.py, add:
    path('teachers/by-dean/', views.get_current_dean_teachers, name='teachers-by-dean'),
    path('teacher/<str:teacher_id>/details/', views.get_teacher_details, name='teacher-details'),
    # Add these to dean_api/urls.py
path('courses/by-dean/', views.get_current_dean_courses, name='courses-by-dean'),
path('courses/create/', views.create_course, name='create-course'),
path('courses/form-data/', views.get_course_form_data, name='course-form-data'),

# Add these to dean_api/urls.py
path('timetable/', views.get_current_dean_timetable, name='get-timetable'),
path('timetable/add/', views.add_timetable_entry, name='add-timetable-entry'),
path('timetable/<int:entry_id>/delete/', views.delete_timetable_entry, name='delete-timetable-entry'),

    # Add these to your urlpatterns
path('dean/<str:dean_id>/update/', views.update_dean_profile, name='update-dean-profile'),
path('dean/<str:dean_id>/change-password/', views.change_dean_password, name='change-dean-password'),

# Add these to dean_api/urls.py
path('announcements/', views.get_current_dean_announcements, name='get-announcements'),
path('announcements/create/', views.create_announcement, name='create-announcement'),
path('announcements/<int:announcement_id>/delete/', views.delete_announcement, name='delete-announcement'),


]