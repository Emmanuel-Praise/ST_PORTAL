# registrar/serializers.py
from rest_framework import serializers
from .models import Student, Teacher, Dean
from core.models import Faculty, Department

class FacultySerializer(serializers.ModelSerializer):
    class Meta:
        model = Faculty
        fields = ['id', 'name', 'code']

class DepartmentSerializer(serializers.ModelSerializer):
    faculty = FacultySerializer(read_only=True)
    
    class Meta:
        model = Department
        fields = ['id', 'name', 'code', 'faculty']

class StudentSerializer(serializers.ModelSerializer):
    faculty_name = serializers.CharField(source='faculty.name', read_only=True)
    department_name = serializers.CharField(source='department.name', read_only=True)
    full_name = serializers.CharField(source='get_full_name', read_only=True)
    
    class Meta:
        model = Student
        fields = [
            'id', 'matricule', 'first_name', 'last_name', 'full_name',
            'gender', 'email', 'phone', 'address', 
            'faculty', 'faculty_name', 'department', 'department_name',
            'level', 'created_at', 'updated_at', 'is_active'
        ]
        read_only_fields = ['created_at', 'updated_at']
    
    def create(self, validated_data):
        # Auto-create user through signal
        return Student.objects.create(**validated_data)
    
    def update(self, instance, validated_data):
        # Update student fields
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()
        
        # Also update the linked user if exists
        if hasattr(instance, 'user_account') and instance.user_account:
            user = instance.user_account
            if 'email' in validated_data:
                user.email = validated_data['email']
            if 'phone' in validated_data:
                user.phone = validated_data['phone']
            if 'first_name' in validated_data:
                user.first_name = validated_data['first_name']
            if 'last_name' in validated_data:
                user.last_name = validated_data['last_name']
            user.save()
        
        return instance

# In registrar/serializers.py - UPDATE TEACHER SERIALIZER TOO

class TeacherSerializer(serializers.ModelSerializer):
    faculty = serializers.PrimaryKeyRelatedField(queryset=Faculty.objects.all())
    faculty_name = serializers.CharField(source='faculty.name', read_only=True)
    full_name = serializers.SerializerMethodField()
    
    class Meta:
        model = Teacher
        fields = [
            'id', 'teacher_id', 'first_name', 'last_name', 'full_name',
            'title', 'gender', 'email', 'phone',
            'faculty', 'faculty_name',
            'created_at', 'updated_at', 'is_active'
        ]
        read_only_fields = ['created_at', 'updated_at']
    
    def get_full_name(self, obj):
        return f"{obj.title} {obj.first_name} {obj.last_name}"
    
    def create(self, validated_data):
        return Teacher.objects.create(**validated_data)
    
    def update(self, instance, validated_data):
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()
        
        # Update linked user
        if hasattr(instance, 'user_account') and instance.user_account:
            user = instance.user_account
            if 'email' in validated_data:
                user.email = validated_data['email']
            if 'phone' in validated_data:
                user.phone = validated_data['phone']
            if 'first_name' in validated_data:
                user.first_name = validated_data['first_name']
            if 'last_name' in validated_data:
                user.last_name = validated_data['last_name']
            user.save()
        
        return instance

# registrar/serializers.py - CORRECTED DEAN SERIALIZER

class DeanSerializer(serializers.ModelSerializer):
    faculty = serializers.PrimaryKeyRelatedField(queryset=Faculty.objects.all())
    faculty_name = serializers.CharField(source='faculty.name', read_only=True)
    full_name = serializers.SerializerMethodField()
    
    class Meta:
        model = Dean
        fields = [
            'id', 'dean_id', 'first_name', 'last_name', 'title',
            'gender', 'email', 'phone', 'faculty', 'faculty_name',
            'full_name', 'created_at', 'updated_at'
        ]
        read_only_fields = ['created_at', 'updated_at']
    
    def get_full_name(self, obj):
        return f"{obj.title} {obj.first_name} {obj.last_name}"
    
    def create(self, validated_data):
        return Dean.objects.create(**validated_data)
    
    def update(self, instance, validated_data):
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()
        
        # Update linked user
        if hasattr(instance, 'user_account') and instance.user_account:
            user = instance.user_account
            if 'email' in validated_data:
                user.email = validated_data['email']
            if 'phone' in validated_data:
                user.phone = validated_data['phone']
            if 'first_name' in validated_data:
                user.first_name = validated_data['first_name']
            if 'last_name' in validated_data:
                user.last_name = validated_data['last_name']
            user.save()
        
        return instance