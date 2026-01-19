# assignments/serializers.py
from rest_framework import serializers
from .models import Assignment, AssignmentSubmission
from registrar.models import Course, Teacher, Student
from datetime import datetime, timezone

class AssignmentSerializer(serializers.ModelSerializer):
    """Serializer for teacher assignments"""
    course_code = serializers.CharField(source='course.code', read_only=True)
    course_name = serializers.CharField(source='course.name', read_only=True)
    teacher_name = serializers.CharField(source='teacher.full_name', read_only=True)
    
    # Status fields - FIX TIMEZONE ISSUES
    is_overdue = serializers.SerializerMethodField()
    days_left = serializers.SerializerMethodField()
    submissions_count = serializers.IntegerField(read_only=True)
    pending_submissions_count = serializers.IntegerField(read_only=True)
    
    # Date formatting
    created_at_formatted = serializers.SerializerMethodField()
    due_date_formatted = serializers.SerializerMethodField()
    due_date_display = serializers.SerializerMethodField()
    
    class Meta:
        model = Assignment
        fields = [
            'id', 'course', 'course_code', 'course_name',
            'teacher', 'teacher_name', 'title', 'description',
            'instructions', 'total_points', 'created_at',
            'due_date', 'submission_deadline', 'is_published',
            'is_active', 'attachment', 'is_overdue', 'days_left',
            'submissions_count', 'pending_submissions_count',
            'created_at_formatted', 'due_date_formatted',
            'due_date_display'
        ]
        read_only_fields = ['teacher', 'faculty', 'created_at']
    
    def get_is_overdue(self, obj):
        """Check if assignment is overdue (timezone safe)"""
        try:
            # Make sure we're comparing aware datetimes
            if obj.due_date and timezone.is_aware(obj.due_date):
                return obj.due_date < timezone.now()
            elif obj.due_date:
                # If due_date is naive, make it aware in the current timezone
                aware_due_date = timezone.make_aware(obj.due_date, timezone.get_current_timezone())
                return aware_due_date < timezone.now()
            return False
        except Exception as e:
            print(f"Error checking if overdue: {e}")
            return False
    
    def get_days_left(self, obj):
        """Calculate days left until due date (timezone safe)"""
        try:
            if obj.due_date:
                # Get current time in same timezone as due_date
                if timezone.is_aware(obj.due_date):
                    now = timezone.now()
                else:
                    # If due_date is naive, make now naive too for comparison
                    now = timezone.now().replace(tzinfo=None)
                    due_date = obj.due_date
                
                # Calculate difference
                diff = obj.due_date - now if timezone.is_aware(obj.due_date) else due_date - now
                
                if diff.days < 0:
                    return 0
                return diff.days
            return 0
        except Exception as e:
            print(f"Error calculating days left: {e}")
            return 0
    
    def get_created_at_formatted(self, obj):
        if obj.created_at:
            return obj.created_at.strftime('%Y-%m-%d %H:%M')
        return ''
    
    def get_due_date_formatted(self, obj):
        if obj.due_date:
            return obj.due_date.strftime('%Y-%m-%d %H:%M')
        return ''
    
    def get_due_date_display(self, obj):
        if obj.due_date:
            return obj.due_date.strftime('%d %b %Y, %I:%M %p')
        return ''



# assignments/serializers.py - UPDATE THE VALIDATION

class AssignmentCreateSerializer(serializers.ModelSerializer):
    """Serializer for creating assignments - SIMPLE VERSION"""
    class Meta:
        model = Assignment
        fields = [
            'course', 'title', 'description', 'instructions',
            'total_points', 'due_date', 'submission_deadline',
            'is_published', 'attachment'
        ]
    
    # REMOVE THE validate_due_date METHOD COMPLETELY
    
    def validate_course(self, value):
        teacher = self.context['teacher']
        if value.teacher != teacher:
            raise serializers.ValidationError("You can only create assignments for your own courses")
        return value

class AssignmentSubmissionSerializer(serializers.ModelSerializer):
    """Serializer for assignment submissions"""
    student_name = serializers.CharField(source='student.full_name', read_only=True)
    student_matricule = serializers.CharField(source='student.matricule', read_only=True)
    assignment_title = serializers.CharField(source='assignment.title', read_only=True)
    
    # Status
    submission_status = serializers.SerializerMethodField()
    submitted_at_formatted = serializers.SerializerMethodField()
    
    class Meta:
        model = AssignmentSubmission
        fields = [
            'id', 'assignment', 'assignment_title',
            'student', 'student_name', 'student_matricule',
            'submitted_file', 'submission_text', 'submitted_at',
            'grade', 'points_awarded', 'feedback', 'graded_at',
            'graded_by', 'is_submitted', 'is_late', 'is_graded',
            'submission_status', 'submitted_at_formatted'
        ]
        read_only_fields = ['student', 'created_at', 'updated_at']
    
    def get_submission_status(self, obj):
        if obj.is_graded:
            return 'graded'
        elif obj.is_submitted:
            return 'submitted'
        else:
            return 'pending'
    
    def get_submitted_at_formatted(self, obj):
        if obj.submitted_at:
            return obj.submitted_at.strftime('%Y-%m-%d %H:%M')
        return None
    

