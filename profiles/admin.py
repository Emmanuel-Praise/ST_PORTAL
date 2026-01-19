# profiles/admin.py
from django.contrib import admin
from .models import TeacherProfile

@admin.register(TeacherProfile)
class TeacherProfileAdmin(admin.ModelAdmin):
    list_display = ('teacher', 'created_at', 'updated_at')
    list_filter = ('created_at', 'updated_at')
    search_fields = ('teacher__teacher_id', 'teacher__first_name', 'teacher__last_name')
    readonly_fields = ('created_at', 'updated_at')
    
    fieldsets = (
        ('Teacher Information', {
            'fields': ('teacher',)
        }),
        ('Profile Information', {
            'fields': ('profile_photo', 'bio', 'office_hours', 'research_interests', 'qualifications')
        }),
        ('Social Links', {
            'fields': ('website', 'linkedin'),
            'classes': ('collapse',)
        }),
        ('Timestamps', {
            'fields': ('created_at', 'updated_at'),
            'classes': ('collapse',)
        }),
    )