# dean_api/serializers.py
from rest_framework import serializers
from .models import Announcement, Timetable
from registrar.models import Student, Teacher, Course, Dean
from core.models import Faculty, Department
from accounts.models import User

# In dean_api/serializers.py - update DeanSerializer
class DeanSerializer(serializers.ModelSerializer):
    faculty_name = serializers.CharField(source='faculty.name', read_only=True)
    faculty_code = serializers.CharField(source='faculty.code', read_only=True)
    faculty_id = serializers.IntegerField(source='faculty.id', read_only=True)
    initials = serializers.SerializerMethodField()
    
    class Meta:
        model = Dean
        fields = [
            'id', 'dean_id', 'first_name', 'last_name', 'title',
            'gender', 'email', 'phone', 'faculty_id', 'faculty_name',
            'faculty_code', 'full_name', 'initials',
            'created_at', 'updated_at'
        ]
        read_only_fields = ['created_at', 'updated_at']
    
    def get_initials(self, obj):
        return f"{obj.first_name[0]}{obj.last_name[0]}" if obj.first_name and obj.last_name else "DU"

class DeanProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = Dean
        fields = ['first_name', 'last_name', 'email', 'phone']
    
    def update(self, instance, validated_data):
        # Also update the linked user account
        user = instance.user_account
        if user and 'email' in validated_data:
            user.email = validated_data['email']
            user.save()
        return super().update(instance, validated_data)

class StudentSerializer(serializers.ModelSerializer):
    faculty_name = serializers.CharField(source='faculty.name', read_only=True)
    department_name = serializers.CharField(source='department.name', read_only=True)
    full_name = serializers.CharField(read_only=True)
    
    class Meta:
        model = Student
        fields = [
            'id', 'matricule', 'first_name', 'last_name', 'gender',
            'email', 'phone', 'address', 'faculty', 'faculty_name',
            'department', 'department_name', 'level', 'full_name'
        ]

class TeacherSerializer(serializers.ModelSerializer):
    faculty_name = serializers.CharField(source='faculty.name', read_only=True)
    full_name = serializers.CharField(read_only=True)
    
    class Meta:
        model = Teacher
        fields = [
            'id', 'teacher_id', 'first_name', 'last_name', 'title',
            'gender', 'email', 'phone', 'faculty', 'faculty_name',
            'full_name'
        ]

class CourseSerializer(serializers.ModelSerializer):
    teacher_name = serializers.CharField(source='teacher.full_name', read_only=True)
    faculty_name = serializers.CharField(source='faculty.name', read_only=True)
    department_name = serializers.CharField(source='department.name', read_only=True)
    
    class Meta:
        model = Course
        fields = [
            'id', 'code', 'name', 'teacher', 'teacher_name',
            'department', 'department_name', 'faculty', 'faculty_name',
            'hours', 'credits', 'level'
        ]

class AnnouncementSerializer(serializers.ModelSerializer):
    author_name = serializers.CharField(source='author.get_full_name', read_only=True)
    faculty_name = serializers.CharField(source='faculty.name', read_only=True)
    
    class Meta:
        model = Announcement
        fields = [
            'id', 'title', 'message', 'author', 'author_name',
            'faculty', 'faculty_name', 'date_posted'
        ]
        read_only_fields = ['author', 'date_posted']

class TimetableSerializer(serializers.ModelSerializer):
    courses = CourseSerializer(many=True, read_only=True)
    faculty_name = serializers.CharField(source='faculty.name', read_only=True)
    
    class Meta:
        model = Timetable
        fields = [
            'id', 'faculty', 'faculty_name', 'day', 'time_slot',
            'hall', 'courses'
        ]