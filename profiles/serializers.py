# profiles/serializers.py
from rest_framework import serializers
from .models import TeacherProfile

class TeacherProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = TeacherProfile
        fields = [
            'id',
            'profile_photo',
            'bio',
            'office_hours',
            'research_interests',
            'qualifications',
            'website',
            'linkedin',
            'created_at',
            'updated_at',
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']

class TeacherProfileUpdateSerializer(serializers.ModelSerializer):
    first_name = serializers.CharField(required=False)
    last_name = serializers.CharField(required=False)
    email = serializers.EmailField(required=False)
    phone = serializers.IntegerField(required=False)
    
    class Meta:
        model = TeacherProfile
        fields = [
            'profile_photo',
            'bio',
            'office_hours',
            'research_interests',
            'qualifications',
            'website',
            'linkedin',
            'first_name',
            'last_name',
            'email',
            'phone',
        ]