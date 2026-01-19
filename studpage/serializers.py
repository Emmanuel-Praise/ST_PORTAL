# studpage/serializers.py
from rest_framework import serializers
from .models import StudentReport, ReportAttachment
from registrar.models import Student, Course, Teacher
from accounts.models import User

class ReportAttachmentSerializer(serializers.ModelSerializer):
    file_url = serializers.SerializerMethodField()
    
    class Meta:
        model = ReportAttachment
        fields = ['id', 'file', 'file_url', 'file_name', 'uploaded_at']
        read_only_fields = ['id', 'uploaded_at']
    
    def get_file_url(self, obj):
        if obj.file:
            return self.context['request'].build_absolute_uri(obj.file.url)
        return None


class StudentReportSerializer(serializers.ModelSerializer):
    student_name = serializers.CharField(source='student.full_name', read_only=True)
    student_matricule = serializers.CharField(source='student.matricule', read_only=True)
    course_name = serializers.CharField(source='course.name', read_only=True, allow_null=True)
    teacher_name = serializers.CharField(source='teacher.full_name', read_only=True, allow_null=True)
    attachments = ReportAttachmentSerializer(many=True, read_only=True)
    
    class Meta:
        model = StudentReport
        fields = [
            'id', 'report_type', 'title', 'description',
            'student', 'student_name', 'student_matricule',
            'course', 'course_name', 'teacher', 'teacher_name',
            'facility', 'status', 'priority',
            'resolved_by', 'resolution_notes', 'resolved_at',
            'created_at', 'updated_at', 'attachments'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at', 'resolved_by', 'resolved_at']


class SimpleCourseSerializer(serializers.ModelSerializer):
    teacher_name = serializers.CharField(source='teacher.full_name', read_only=True)
    
    class Meta:
        model = Course
        fields = ['id', 'code', 'name', 'teacher', 'teacher_name']


class SimpleTeacherSerializer(serializers.ModelSerializer):
    class Meta:
        model = Teacher
        fields = ['id', 'teacher_id', 'full_name']


class DashboardDataSerializer(serializers.Serializer):
    nickname = serializers.CharField()
    today_courses = SimpleCourseSerializer(many=True)
    announcements = serializers.ListField()
    upcoming_events = serializers.ListField()
    has_pending_reports = serializers.BooleanField()