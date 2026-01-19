# accounts/serializers.py
from rest_framework import serializers
from django.contrib.auth import authenticate
from .models import User
from registrar.models import Student, Teacher, Dean
from core.models import Faculty, Department

class UserLoginSerializer(serializers.Serializer):
    username = serializers.CharField()
    password = serializers.CharField(write_only=True)
    
    def validate(self, data):
        username = data.get('username')
        password = data.get('password')
        
        if username and password:
            user = authenticate(username=username, password=password)
            
            if user:
                if not user.is_active:
                    raise serializers.ValidationError("User account is disabled.")
                data['user'] = user
                # Generate or get token
                from rest_framework.authtoken.models import Token
                token, created = Token.objects.get_or_create(user=user)
                data['token'] = token.key
            else:
                raise serializers.ValidationError("Unable to log in with provided credentials.")
        else:
            raise serializers.ValidationError("Must include 'username' and 'password'.")
        
        return data

class UserSerializer(serializers.ModelSerializer):
    full_name = serializers.SerializerMethodField()
    
    class Meta:
        model = User
        fields = [
            'id', 'username', 'email', 'role', 'matric', 'staff_id', 
            'dean_id', 'phone', 'first_name', 'last_name', 'full_name',
            'status', 'is_active', 'date_joined'
        ]
        read_only_fields = ['date_joined']
    
    def get_full_name(self, obj):
        return obj.get_full_name()

class StudentSerializer(serializers.ModelSerializer):
    faculty_name = serializers.CharField(source='faculty.name', read_only=True)
    department_name = serializers.CharField(source='department.name', read_only=True)
    
    class Meta:
        model = Student
        fields = [
            'id', 'matricule', 'first_name', 'last_name', 'full_name',
            'gender', 'email', 'phone', 'address', 'faculty', 'faculty_name',
            'department', 'department_name', 'level', 'created_at'
        ]

class TeacherSerializer(serializers.ModelSerializer):
    faculty_name = serializers.CharField(source='faculty.name', read_only=True)
    department_name = serializers.CharField(source='department.name', read_only=True)
    
    class Meta:
        model = Teacher
        fields = [
            'id', 'teacher_id', 'first_name', 'last_name', 'full_name',
            'title', 'gender', 'email', 'phone', 'faculty', 'faculty_name',
            'department', 'department_name', 'created_at'
        ]

class DeanSerializer(serializers.ModelSerializer):
    faculty_name = serializers.CharField(source='faculty.name', read_only=True)
    
    class Meta:
        model = Dean
        fields = [
            'id', 'dean_id', 'first_name', 'last_name', 'full_name',
            'title', 'gender', 'email', 'phone', 'faculty', 'faculty_name',
            'created_at'
        ]

class FacultySerializer(serializers.ModelSerializer):
    class Meta:
        model = Faculty
        fields = ['id', 'name', 'code']

class DepartmentSerializer(serializers.ModelSerializer):
    faculty_name = serializers.CharField(source='faculty.name', read_only=True)
    
    class Meta:
        model = Department
        fields = ['id', 'name', 'code', 'faculty', 'faculty_name']