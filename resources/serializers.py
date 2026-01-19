# resources/serializers.py
from rest_framework import serializers
from .models import CourseResource, VideoResource
from registrar.models import Course, Teacher

class CourseResourceSerializer(serializers.ModelSerializer):
    """Serializer for course resources"""
    course_code = serializers.CharField(source='course.code', read_only=True)
    course_name = serializers.CharField(source='course.name', read_only=True)
    teacher_name = serializers.CharField(source='teacher.full_name', read_only=True)
    
    # File info
    file_url = serializers.SerializerMethodField()
    file_size_display = serializers.SerializerMethodField()
    icon_name = serializers.SerializerMethodField()
    
    # Date formatting
    created_at_formatted = serializers.SerializerMethodField()
    updated_at_formatted = serializers.SerializerMethodField()
    
    class Meta:
        model = CourseResource
        fields = [
            'id', 'course', 'course_code', 'course_name',
            'teacher', 'teacher_name', 'title', 'description',
            'resource_type', 'file', 'file_name', 'file_size',
            'url', 'thumbnail_url', 'is_published', 'created_at',
            'updated_at', 'file_url', 'file_size_display', 'icon_name',
            'created_at_formatted', 'updated_at_formatted'
        ]
        read_only_fields = ['teacher', 'faculty', 'created_at', 'updated_at']
    
    def get_file_url(self, obj):
        if obj.file:
            request = self.context.get('request')
            if request:
                return request.build_absolute_uri(obj.file.url)
            return obj.file.url
        return None
    
    def get_file_size_display(self, obj):
        return obj.file_size_display
    
    def get_icon_name(self, obj):
        return obj.icon_name
    
    def get_created_at_formatted(self, obj):
        return obj.created_at.strftime('%d %b %Y')
    
    def get_updated_at_formatted(self, obj):
        return obj.updated_at.strftime('%d %b %Y')
    
    def create(self, validated_data):
        teacher = self.context['teacher']
        course = validated_data['course']
        
        # Create resource
        resource = CourseResource.objects.create(
            **validated_data,
            teacher=teacher,
            faculty=teacher.faculty
        )
        return resource

class ResourceCreateSerializer(serializers.ModelSerializer):
    """Serializer for creating resources"""
    class Meta:
        model = CourseResource
        fields = [
            'course', 'title', 'description', 'resource_type',
            'file', 'url', 'thumbnail_url', 'is_published'
        ]
    
    def validate(self, data):
        # Validate that either file or URL is provided
        if not data.get('file') and not data.get('url'):
            raise serializers.ValidationError("Either a file or URL must be provided")
        return data
    
    def validate_course(self, value):
        teacher = self.context['teacher']
        if value.teacher != teacher:
            raise serializers.ValidationError("You can only add resources to your own courses")
        return value

class VideoResourceCreateSerializer(serializers.ModelSerializer):
    """Serializer for creating video resources"""
    title = serializers.CharField(write_only=True)
    description = serializers.CharField(write_only=True, required=False, allow_blank=True)
    
    class Meta:
        model = VideoResource
        fields = [
            'title', 'description', 'platform', 'url',
            'thumbnail_url', 'duration', 'embed_code'
        ]
    
    def create(self, validated_data):
        teacher = self.context['teacher']
        course = self.context['course']
        
        # Extract resource data
        title = validated_data.pop('title')
        description = validated_data.pop('description', '')
        
        # Create the base resource
        resource = CourseResource.objects.create(
            course=course,
            teacher=teacher,
            faculty=teacher.faculty,
            title=title,
            description=description,
            resource_type='video',
            url=validated_data.get('url'),
            thumbnail_url=validated_data.get('thumbnail_url'),
            is_published=True
        )
        
        # Create video details
        video = VideoResource.objects.create(
            resource=resource,
            platform=validated_data.get('platform', 'youtube'),
            duration=validated_data.get('duration'),
            embed_code=validated_data.get('embed_code')
        )
        
        return video