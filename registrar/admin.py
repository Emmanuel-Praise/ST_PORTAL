# registrar/admin.py - CORRECTED
from django.contrib import admin
from django.contrib.auth import get_user_model
from .models import Student, Teacher, Dean, Course, CourseEnrollment


admin.site.register(Course)
admin.site.register(CourseEnrollment)