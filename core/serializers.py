# core/serializers.py
from rest_framework import serializers
from .models import Faculty, Department

class FacultySerializer(serializers.ModelSerializer):
    class Meta:
        model = Faculty
        fields = ['id', 'name', 'code', 'is_active']

class DepartmentSerializer(serializers.ModelSerializer):
    faculty = FacultySerializer(read_only=True)
    faculty_id = serializers.PrimaryKeyRelatedField(
        queryset=Faculty.objects.all(), 
        source='faculty',
        write_only=True
    )
    
    class Meta:
        model = Department
        fields = ['id', 'name', 'code', 'faculty', 'faculty_id', 'is_active']