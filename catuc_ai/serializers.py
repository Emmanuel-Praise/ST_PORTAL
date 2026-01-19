# catuc_ai/serializers.py
from rest_framework import serializers
from .models import AIConversation, AIMessage

class AIMessageSerializer(serializers.ModelSerializer):
    class Meta:
        model = AIMessage
        fields = ['id', 'role', 'content', 'timestamp', 'tokens_used']
        read_only_fields = ['id', 'timestamp']


class AIConversationSerializer(serializers.ModelSerializer):
    messages = AIMessageSerializer(many=True, read_only=True)
    message_count = serializers.SerializerMethodField()
    
    class Meta:
        model = AIConversation
        fields = ['id', 'ai_type', 'title', 'created_at', 'updated_at', 'expires_at', 'messages', 'message_count']
        read_only_fields = ['id', 'created_at', 'updated_at', 'expires_at']
    
    def get_message_count(self, obj):
        return obj.messages.count()


class AIConversationListSerializer(serializers.ModelSerializer):
    """Lighter serializer for list views"""
    message_count = serializers.SerializerMethodField()
    last_message = serializers.SerializerMethodField()
    
    class Meta:
        model = AIConversation
        fields = ['id', 'ai_type', 'title', 'created_at', 'updated_at', 'expires_at', 'message_count', 'last_message']
    
    def get_message_count(self, obj):
        return obj.messages.count()
    
    def get_last_message(self, obj):
        last_msg = obj.messages.last()
        if last_msg:
            return {
                'content': last_msg.content[:100] + '...' if len(last_msg.content) > 100 else last_msg.content,
                'timestamp': last_msg.timestamp
            }
        return None


class ChatRequestSerializer(serializers.Serializer):
    conversation_id = serializers.IntegerField(required=False, allow_null=True)
    message = serializers.CharField(required=True)
    ai_type = serializers.ChoiceField(choices=['code', 'chat'], required=True)
    conversation_title = serializers.CharField(required=False, allow_blank=True, max_length=255)