# attendance/serializers.py
from rest_framework import serializers
from .models import AttendanceRecord, StudentAttendance
from registrar.models import Course, Student, Teacher
from django.db.models import Q

class StudentAttendanceSerializer(serializers.ModelSerializer):
    """Serializer for individual student attendance"""
    student_id = serializers.CharField(source='student.id', read_only=True)
    matricule = serializers.CharField(source='student.matricule', read_only=True)
    name = serializers.CharField(source='student.full_name', read_only=True)
    department = serializers.CharField(read_only=True)
    
    class Meta:
        model = StudentAttendance
        fields = ['id', 'student_id', 'matricule', 'name', 'department', 'is_present']
        read_only_fields = ['attendance_record', 'student', 'department']

class AttendanceRecordSerializer(serializers.ModelSerializer):
    """Serializer for attendance records"""
    course_code = serializers.CharField(source='course.code', read_only=True)
    course_name = serializers.CharField(source='course.name', read_only=True)
    teacher_name = serializers.CharField(source='teacher.full_name', read_only=True)
    date_formatted = serializers.SerializerMethodField()
    
    class Meta:
        model = AttendanceRecord
        fields = [
            'id', 'course', 'course_code', 'course_name',
            'teacher', 'teacher_name', 'date', 'date_formatted',
            'total_students', 'present_count', 'absent_count',
            'percentage', 'created_at'
        ]
        read_only_fields = ['teacher', 'total_students', 'present_count', 'absent_count', 'percentage']
    
    def get_date_formatted(self, obj):
        return obj.date.strftime('%d %b %Y')

class AttendanceCreateSerializer(serializers.Serializer):
    """Serializer for creating attendance records"""
    date = serializers.DateField(required=True)
    attendances = serializers.ListField(
        child=serializers.DictField(),
        required=True
    )
    
    def validate(self, data):
        course_id = self.context['course_id']
        teacher_id = self.context['teacher_id']
        
        # Check if course exists
        try:
            course = Course.objects.get(id=course_id)
            teacher = Teacher.objects.get(teacher_id=teacher_id)
            
            # Verify teacher teaches this course
            if course.teacher != teacher:
                raise serializers.ValidationError("You are not assigned to teach this course")
            
            # Check if attendance already exists for this date
            if AttendanceRecord.objects.filter(course=course, date=data['date']).exists():
                raise serializers.ValidationError("Attendance already recorded for this date")
                
        except Course.DoesNotExist:
            raise serializers.ValidationError(f"Course with ID {course_id} not found")
        except Teacher.DoesNotExist:
            raise serializers.ValidationError(f"Teacher with ID {teacher_id} not found")
        
        return data

class StudentDepartmentSerializer(serializers.ModelSerializer):
    """Serializer for students grouped by department"""
    department_name = serializers.CharField(source='department.name', read_only=True)
    matricule = serializers.CharField(read_only=True)
    full_name = serializers.CharField(read_only=True)
    
    class Meta:
        model = Student
        fields = ['id', 'matricule', 'full_name', 'department_name']