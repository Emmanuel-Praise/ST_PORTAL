# exams/serializers.py
from rest_framework import serializers
from .models import CA, CAMark, Exam, ExamQuestion, ExamMark, FinalResult
from registrar.models import Course, Student, Teacher

class CASerializer(serializers.ModelSerializer):
    course_code = serializers.CharField(source='course.code', read_only=True)
    course_name = serializers.CharField(source='course.name', read_only=True)
    teacher_name = serializers.CharField(source='teacher.full_name', read_only=True)
    student_count = serializers.SerializerMethodField()
    
    class Meta:
        model = CA
        fields = [
            'id', 'course', 'course_code', 'course_name', 'teacher', 'teacher_name',
            'title', 'total_marks', 'created_at', 'updated_at', 'is_active',
            'student_count'
        ]
        read_only_fields = ['created_at', 'updated_at']
    
    def get_student_count(self, obj):
        return obj.enrolled_students.count()

class CAMarkSerializer(serializers.ModelSerializer):
    student_matricule = serializers.CharField(source='student.matricule', read_only=True)
    student_name = serializers.CharField(source='student.full_name', read_only=True)
    ca_title = serializers.CharField(source='ca.title', read_only=True)
    percentage = serializers.SerializerMethodField()
    
    class Meta:
        model = CAMark
        fields = [
            'id', 'ca', 'ca_title', 'student', 'student_matricule', 'student_name',
            'marks_obtained', 'percentage', 'created_at', 'updated_at'
        ]
        read_only_fields = ['created_at', 'updated_at']
    
    def get_percentage(self, obj):
        return obj.percentage

# exams/serializers.py - Updated fields
class ExamQuestionSerializer(serializers.ModelSerializer):
    class Meta:
        model = ExamQuestion
        fields = ['id', 'exam', 'question_number', 'description', 'max_marks']  # Changed from 'marks' to 'max_marks'
        read_only_fields = ['id']

class ExamSerializer(serializers.ModelSerializer):
    course_code = serializers.CharField(source='course.code', read_only=True)
    course_name = serializers.CharField(source='course.name', read_only=True)
    teacher_name = serializers.CharField(source='teacher.full_name', read_only=True)
    questions = ExamQuestionSerializer(many=True, read_only=True)
    question_count = serializers.SerializerMethodField()
    total_question_marks = serializers.SerializerMethodField()  # This will now use max_marks
    can_submit = serializers.SerializerMethodField()
    student_count = serializers.SerializerMethodField()
    
    class Meta:
        model = Exam
        fields = [
            'id', 'course', 'course_code', 'course_name', 'teacher', 'teacher_name',
            'exam_type', 'title', 'semester', 'year', 'total_marks', 
            'is_submitted', 'submission_count', 'created_at', 'updated_at',
            'questions', 'question_count', 'total_question_marks',
            'can_submit', 'student_count'
        ]
        read_only_fields = ['created_at', 'updated_at', 'submission_count', 'is_submitted']
    
    def get_question_count(self, obj):
        return obj.question_count
    
    def get_total_question_marks(self, obj):
        return obj.total_question_marks  # This will now use max_marks field
    
    def get_can_submit(self, obj):
        return obj.can_submit()
    
    def get_student_count(self, obj):
        return obj.enrolled_students.count()

class ExamMarkSerializer(serializers.ModelSerializer):
    student_matricule = serializers.CharField(source='student.matricule', read_only=True)
    student_name = serializers.CharField(source='student.full_name', read_only=True)
    question_number = serializers.CharField(source='exam_question.question_number', read_only=True)
    question_description = serializers.CharField(source='exam_question.description', read_only=True)
    question_marks = serializers.FloatField(source='exam_question.max_marks', read_only=True)  # Changed to max_marks
    is_marked = serializers.BooleanField(read_only=True)
    
    class Meta:
        model = ExamMark
        fields = [
            'id', 'exam_question', 'question_number', 'question_description',
            'question_marks', 'student', 'student_matricule', 'student_name',
            'marks_obtained', 'is_marked', 'created_at', 'updated_at'
        ]
        read_only_fields = ['created_at', 'updated_at']

class FinalResultSerializer(serializers.ModelSerializer):
    student_matricule = serializers.CharField(source='student.matricule', read_only=True)
    student_name = serializers.CharField(source='student.full_name', read_only=True)
    course_code = serializers.CharField(source='course.code', read_only=True)
    course_name = serializers.CharField(source='course.name', read_only=True)
    
    class Meta:
        model = FinalResult
        fields = [
            'id', 'course', 'course_code', 'course_name', 'student', 
            'student_matricule', 'student_name', 'semester', 'year',
            'total_ca_marks', 'total_ca_possible', 'ca_score_out_of_30',
            'exam_score', 'total_score', 'percentage', 'grade',
            'is_published', 'calculated_at'
        ]
        read_only_fields = ['calculated_at']


