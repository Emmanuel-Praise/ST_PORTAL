# accounts/admin.py
from django.contrib import admin
from django.contrib.auth.admin import UserAdmin
from .models import PasswordResetToken, PreRegisteredMatricule, StudentRegistrationRequest, User, PreRegisteredID, UserActivityLog

class CustomUserAdmin(UserAdmin):
    list_display = ('username', 'email', 'role', 'matric', 'staff_id', 'dean_id', 'is_active', 'date_joined')
    list_filter = ('role', 'is_active', 'is_staff', 'date_joined')
    search_fields = ('username', 'email', 'matric', 'staff_id', 'dean_id', 'first_name', 'last_name')
    ordering = ('-date_joined',)
    
    fieldsets = (
        (None, {'fields': ('username', 'password')}),
        ('Personal info', {'fields': ('first_name', 'last_name', 'email', 'phone')}),
        ('University Info', {'fields': ('role', 'matric', 'staff_id', 'dean_id')}),
        ('Permissions', {'fields': ('is_active', 'is_staff', 'is_superuser', 'groups', 'user_permissions')}),
        ('Important dates', {'fields': ('last_login', 'date_joined')}),
    )
    
    add_fieldsets = (
        (None, {
            'classes': ('wide',),
            'fields': ('username', 'email', 'role', 'password1', 'password2'),
        }),
    )

@admin.register(PreRegisteredID)
class PreRegisteredIDAdmin(admin.ModelAdmin):
    list_display = ('role', 'role_id', 'is_used', 'created_at')
    list_filter = ('role', 'is_used')
    search_fields = ('role_id',)
    readonly_fields = ('created_at',)

# Register your models
admin.site.register(User, CustomUserAdmin)

# registrar/admin.py
from django.contrib import admin
from registrar.models import Student, Teacher, Dean
from accounts.models import User

class StudentAdmin(admin.ModelAdmin):
    list_display = ('matricule', 'full_name', 'email', 'faculty', 'department', 'level', 'has_user_account')
    list_filter = ('faculty', 'department', 'level', 'gender')
    search_fields = ('matricule', 'first_name', 'last_name', 'email')
    readonly_fields = ('created_at', 'updated_at')
    
    def has_user_account(self, obj):
        return hasattr(obj, 'user_account') and obj.user_account is not None
    has_user_account.boolean = True
    has_user_account.short_description = 'Has User Account'

class TeacherAdmin(admin.ModelAdmin):
    list_display = ('teacher_id', 'full_name', 'email', 'faculty', 'has_user_account')
    list_filter = ('faculty', 'title', 'gender')
    search_fields = ('teacher_id', 'first_name', 'last_name', 'email')
    readonly_fields = ('created_at', 'updated_at')
    
    def has_user_account(self, obj):
        return hasattr(obj, 'user_account') and obj.user_account is not None
    has_user_account.boolean = True

class DeanAdmin(admin.ModelAdmin):
    list_display = ('dean_id', 'full_name', 'email', 'faculty', 'has_user_account')
    list_filter = ('faculty', 'title', 'gender')
    search_fields = ('dean_id', 'first_name', 'last_name', 'email')
    readonly_fields = ('created_at', 'updated_at')
    
    def has_user_account(self, obj):
        return hasattr(obj, 'user_account') and obj.user_account is not None
    has_user_account.boolean = True

admin.site.register(Student, StudentAdmin)
admin.site.register(Teacher, TeacherAdmin)
admin.site.register(Dean, DeanAdmin)


@admin.register(PreRegisteredMatricule)
class PreRegisteredMatriculeAdmin(admin.ModelAdmin):
    list_display = ('matricule', 'created_at')
    search_fields = ('matricule',)
    list_filter = ('created_at',)
    readonly_fields = ('created_at',)

@admin.register(StudentRegistrationRequest)
class StudentRegistrationRequestAdmin(admin.ModelAdmin):
    list_display = ('matricule', 'first_name', 'last_name', 'email', 'status', 'submitted_at')
    list_filter = ('status', 'level', 'gender', 'submitted_at')
    search_fields = ('matricule', 'first_name', 'last_name', 'email')
    readonly_fields = ('submitted_at', 'reviewed_at', 'processed_at')

@admin.register(UserActivityLog)
class UserActivityLogAdmin(admin.ModelAdmin):
    list_display = ('user', 'action', 'ip_address', 'timestamp')
    list_filter = ('action', 'timestamp')
    search_fields = ('user__username', 'user__email', 'ip_address')
    readonly_fields = ('timestamp',)

@admin.register(PasswordResetToken)
class PasswordResetTokenAdmin(admin.ModelAdmin):
    list_display = ('user', 'token', 'is_used', 'created_at', 'expires_at')
    list_filter = ('is_used', 'created_at')
    search_fields = ('user__username', 'user__email', 'token')
    readonly_fields = ('created_at', 'expires_at')



