from django.urls import path, include
from rest_framework.routers import DefaultRouter
from . import views

# Create router for existing viewset
router = DefaultRouter()
router.register(r'users', views.UserViewSet)
router.register(r'students', views.StudentViewSet)
router.register(r'teachers', views.TeacherViewSet)
router.register(r'deans', views.DeanViewSet)
router.register(r'faculties', views.FacultyViewSet)
router.register(r'departments', views.DepartmentViewSet)

urlpatterns = [
    # ========== EXISTING API ENDPOINTS ==========
    path('', include(router.urls)),
    path('login/', views.CustomAuthToken.as_view(), name='login'),
    path('unified-login/', views.unified_login, name='unified_login'),  # Add this
    path('dashboard/', views.DashboardView.as_view(), name='dashboard'),
    
    # ========== NEW REGISTRATION ENDPOINTS ==========
    # Public registration endpoints
    path('check-matricule/', views.check_matricule, name='check_matricule'),
    path('register-student/', views.register_student, name='register_student'),
    path('login-student/', views.login_student, name='login_student'),
    path('faculties-list/', views.get_faculties_list, name='get_faculties_list'),
    path('departments-list/', views.get_departments_list, name='get_departments_list'),
    
    # Admin endpoints
    path('admin/pending-requests/', views.get_pending_requests, name='get_pending_requests'),
    path('admin/approve-request/<int:request_id>/', views.approve_request, name='approve_request'),
    path('admin/reject-request/<int:request_id>/', views.reject_request, name='reject_request'),

    # Add this line to accounts/urls.py
path('dashboard-stats/', views.get_dashboard_stats, name='dashboard_stats'),
path('admin/bulk-upload-matricules/', views.bulk_upload_matricules, name='bulk_upload_matricules'),


]