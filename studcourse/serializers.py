# studcourse/serializers.py
from rest_framework import serializers
from registrar.models import Course, Teacher, Department, Faculty


class TeacherSimpleSerializer(serializers.ModelSerializer):
    """Simple teacher serializer for course listing"""
    full_name = serializers.SerializerMethodField()
    
    class Meta:
        model = Teacher
        fields = ['teacher_id', 'title', 'first_name', 'last_name', 'full_name']
    
    def get_full_name(self, obj):
        return f"{obj.title} {obj.first_name} {obj.last_name}"


class DepartmentSimpleSerializer(serializers.ModelSerializer):
    class Meta:
        model = Department
        fields = ['id', 'code', 'name']


class FacultySimpleSerializer(serializers.ModelSerializer):
    class Meta:
        model = Faculty
        fields = ['id', 'code', 'name']


class CourseSerializer(serializers.ModelSerializer):
    """Serializer for course listing"""
    teacher = TeacherSimpleSerializer()
    department = DepartmentSimpleSerializer()
    faculty = FacultySimpleSerializer()
    instructor = serializers.SerializerMethodField()
    
    class Meta:
        model = Course
        fields = [
            'id', 
            'code', 
            'name', 
            'teacher',
            'department',
            'faculty',
            'credits',
            'hours',
            'level',
            'semester',
            'instructor',
        ]
    
    def get_instructor(self, obj):
        return f"{obj.teacher.title} {obj.teacher.first_name} {obj.teacher.last_name}"


class CourseDetailSerializer(serializers.ModelSerializer):
    """Detailed serializer for course information"""
    teacher = TeacherSimpleSerializer()
    department = DepartmentSimpleSerializer()
    faculty = FacultySimpleSerializer()
    instructor = serializers.SerializerMethodField()
    
    class Meta:
        model = Course
        fields = [
            'id',
            'code',
            'name',
            'teacher',
            'department',
            'faculty',
            'credits',
            'hours',
            'level',
            'semester',
            'instructor',
            'created_at',
            'updated_at',
        ]
    
    def get_instructor(self, obj):
        return f"{obj.teacher.title} {obj.teacher.first_name} {obj.teacher.last_name}"