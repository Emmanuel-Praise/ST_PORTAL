# livestream/serializers.py
from rest_framework import serializers
from .models import ActiveLivestream, LivestreamComment, UserLivestreamStats

class StreamerSerializer(serializers.Serializer):
    """Serializer for streamer info without sensitive data"""
    id = serializers.IntegerField()
    username = serializers.CharField()
    first_name = serializers.CharField()
    last_name = serializers.CharField()
    # Don't include matric or other sensitive info

class ActiveLivestreamSerializer(serializers.ModelSerializer):
    streamer = StreamerSerializer(read_only=True)
    duration_seconds = serializers.SerializerMethodField()
    
    class Meta:
        model = ActiveLivestream
        fields = [
            'id',
            'streamer',
            'channel_name',
            'title',
            'viewer_count',
            'started_at',
            'is_active',
            'duration_seconds'
        ]
    
    def get_duration_seconds(self, obj):
        return obj.get_duration_seconds()

class LivestreamCommentSerializer(serializers.ModelSerializer):
    user_name = serializers.SerializerMethodField()
    
    class Meta:
        model = LivestreamComment
        fields = ['id', 'user_name', 'text', 'created_at']
    
    def get_user_name(self, obj):
        """Return only first name and last initial"""
        return f"{obj.user.first_name} {obj.user.last_name[0]}." if obj.user.last_name else obj.user.first_name

class UserLivestreamStatsSerializer(serializers.ModelSerializer):
    class Meta:
        model = UserLivestreamStats
        fields = [
            'total_stream_duration',
            'streams_today',
            'today_duration',
            'last_stream_date'
        ]