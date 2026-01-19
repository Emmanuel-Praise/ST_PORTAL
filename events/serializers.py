# events/serializers.py
from rest_framework import serializers
from .models import Event, EventImage
from django.utils import timezone

class EventImageSerializer(serializers.ModelSerializer):
    image_url = serializers.SerializerMethodField()
    
    class Meta:
        model = EventImage
        fields = ['id', 'image', 'image_url', 'caption', 'is_primary', 'uploaded_at']
        read_only_fields = ['id', 'uploaded_at']
    
    def get_image_url(self, obj):
        if obj.image:
            return self.context['request'].build_absolute_uri(obj.image.url)
        return None


class EventSerializer(serializers.ModelSerializer):
    images = EventImageSerializer(many=True, read_only=True)
    is_upcoming = serializers.BooleanField(read_only=True)
    is_ongoing = serializers.BooleanField(read_only=True)
    registration_count = serializers.SerializerMethodField()
    
    class Meta:
        model = Event
        fields = [
            'id', 'title', 'description', 'event_type', 'location',
            'start_date', 'end_date', 'organizer', 'faculty', 'department',
            'max_participants', 'is_published', 'created_at', 'updated_at',
            'images', 'is_upcoming', 'is_ongoing', 'registration_count'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']
    
    def get_registration_count(self, obj):
        return obj.registrations.count()