from rest_framework import serializers
from .models import TeacherActivity, TeacherAnnouncement
from registrar.models import Teacher, Course

class SimpleCourseSerializer(serializers.ModelSerializer):
    """Simple course serializer for dashboard"""
    class Meta:
        model = Course
        fields = ['id', 'code', 'name']

class TeacherActivitySerializer(serializers.ModelSerializer):
    """Serializer for teacher activities"""
    teacher_name = serializers.CharField(source='teacher.full_name', read_only=True)
    
    class Meta:
        model = TeacherActivity
        fields = [
            'id', 'title', 'description', 'activity_type',
            'day_of_week', 'start_time', 'end_time', 'venue',
            'goal', 'teacher_name', 'is_active', 'created_at'
        ]
        read_only_fields = ['teacher', 'faculty']

class TeacherAnnouncementSerializer(serializers.ModelSerializer):
    """Serializer for teacher announcements"""
    teacher_name = serializers.CharField(source='teacher.full_name', read_only=True)
    
    class Meta:
        model = TeacherAnnouncement
        fields = [
            'id', 'title', 'message', 'teacher_name',
            'is_urgent', 'created_at'
        ]
        read_only_fields = ['teacher', 'faculty']