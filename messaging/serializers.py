# messaging/serializers.py - FIXED VERSION
import uuid
from rest_framework import serializers
from django.contrib.auth import get_user_model
from django.db.models import Max, Q
from .models import (
    Conversation, PrivateChat, Group, CourseChat, 
    Participant, Message, MessageReadReceipt
)

User = get_user_model()

class UserSerializer(serializers.ModelSerializer):
    full_name = serializers.SerializerMethodField()
    identifier = serializers.SerializerMethodField()
    user_type = serializers.CharField(source='role')  # Map role to user_type
    
    class Meta:
        model = User
        fields = [
            'id', 'username', 'first_name', 'last_name', 'email', 'user_type',
            'matric', 'dean_id', 'staff_id', 'identifier',
            'profile_picture', 'is_online', 'last_seen', 'full_name'
        ]
        read_only_fields = ['username', 'email']  # Optional: make these read-only
    
    def get_full_name(self, obj):
        if obj.first_name and obj.last_name:
            return f"{obj.first_name} {obj.last_name}"
        return obj.username
    
    def get_identifier(self, obj):
        """Get the appropriate identifier based on user type/role"""
        # Use obj.role instead of obj.user_type since user_type is a serializer field
        user_role = obj.role  # This is the actual field in your model
        
        if user_role == 'student' and obj.matric:
            return obj.matric
        elif user_role == 'dean' and obj.dean_id:
            return obj.dean_id
        elif user_role in ['teacher', 'staff'] and obj.staff_id:
            return obj.staff_id
        return ''
    

# In serializers.py - Update MessageSerializer
class MessageSerializer(serializers.ModelSerializer):
    sender = UserSerializer(read_only=True)
    file_url = serializers.SerializerMethodField()
    is_read = serializers.SerializerMethodField()
    is_delivered = serializers.SerializerMethodField()
    delivered_at = serializers.DateTimeField(read_only=True)
    text = serializers.CharField(source='content', read_only=True)
    conversation = serializers.UUIDField()
    
    class Meta:
        model = Message
        fields = ['id', 'conversation', 'sender', 'message_type', 'content',
                  'file', 'file_url', 'file_size', 'created_at', 'updated_at',
                  'is_deleted', 'is_read', 'is_delivered', 'delivered_at', 'text']
        read_only_fields = ['id', 'created_at', 'updated_at', 'is_deleted', 'delivered_at']
    
    def get_file_url(self, obj):
        if obj.file:
            request = self.context.get('request')
            if request:
                return request.build_absolute_uri(obj.file.url)
            return obj.file.url
        return None
    
    def get_is_read(self, obj):
        """Check if the RECIPIENT has read this message (for the sender's perspective)"""
        request = self.context.get('request')
        if not request or not request.user:
            return False
        
        # If current user is the sender, check if recipient has read it
        if obj.sender == request.user:
            return obj.is_read_by_recipient
        else:
            # If current user is the recipient, check if they have read it
            return MessageReadReceipt.objects.filter(
                message=obj,
                user=request.user
            ).exists()
    
    def get_is_delivered(self, obj):
        """Check if message has been delivered"""
        return obj.is_delivered
    
    def create(self, validated_data):
        request = self.context.get('request')
        conversation_id = validated_data.get('conversation')
        
        try:
            conversation = Conversation.objects.get(id=conversation_id)
        except Conversation.DoesNotExist:
            raise serializers.ValidationError("Conversation not found")
        
        message = Message.objects.create(
            conversation=conversation,
            sender=request.user,
            content=validated_data.get('content'),
            message_type=validated_data.get('message_type', 'text'),
            file=validated_data.get('file'),
            file_size=validated_data.get('file_size', 0),
        )
        
        # Mark as delivered immediately (in real app, this would be when it reaches server)
        message.mark_as_delivered()
        
        return message


class ParticipantSerializer(serializers.ModelSerializer):
    user = UserSerializer(read_only=True)
    
    class Meta:
        model = Participant
        fields = ['id', 'user', 'conversation', 'joined_at', 'last_read_at',
                  'is_admin', 'is_blocked', 'blocked_by', 'blocked_at']

class PrivateChatSerializer(serializers.ModelSerializer):
    conversation_id = serializers.UUIDField(source='conversation.id', read_only=True)
    other_user = serializers.SerializerMethodField()
    last_message = serializers.SerializerMethodField()
    unread_count = serializers.SerializerMethodField()
    
    class Meta:
        model = PrivateChat
        fields = [
            'id',  # PrivateChat model ID (numeric)
            'conversation_id',  # Conversation UUID
            'user1',
            'user2',
            'created_at',
            'other_user',
            'last_message',
            'unread_count',
        ]
        read_only_fields = ['id', 'conversation_id', 'created_at']

    def get_other_user(self, obj):
        request = self.context.get('request')
        if request and request.user:
            # Determine which user is the other user
            if obj.user1 == request.user:
                return UserSerializer(obj.user2).data
            elif obj.user2 == request.user:
                return UserSerializer(obj.user1).data
        return None

    def get_last_message(self, obj):
        try:
            last_msg = Message.objects.filter(
                conversation=obj.conversation, 
                is_deleted=False
            ).order_by('-created_at').first()
            if last_msg:
                return MessageSerializer(last_msg, context=self.context).data
        except Exception as e:
            print(f"Error getting last message: {e}")
        return None

    def get_unread_count(self, obj):
        request = self.context.get('request')
        if request and request.user:
            try:
                participant = Participant.objects.get(
                    conversation=obj.conversation,
                    user=request.user
                )
                # Calculate unread messages count
                unread_count = Message.objects.filter(
                    conversation=obj.conversation,
                    created_at__gt=participant.last_read_at,
                    is_deleted=False
                ).exclude(sender=request.user).count()
                return unread_count
            except Participant.DoesNotExist:
                return 0
        return 0

class GroupSerializer(serializers.ModelSerializer):
    conversation_id = serializers.UUIDField(source='conversation.id', read_only=True)
    creator = UserSerializer(read_only=True)
    members_count = serializers.SerializerMethodField()
    last_message = serializers.SerializerMethodField()
    unread_count = serializers.SerializerMethodField()
    participants = serializers.SerializerMethodField()  # Add this
    
    class Meta:
        model = Group
        fields = ['id', 'conversation_id', 'name', 'description', 'code',
                  'creator', 'created_at', 'avatar', 'is_public', 'allow_join_by_code',
                  'members_count', 'last_message', 'unread_count', 'participants']
    
    def get_members_count(self, obj):
        return obj.conversation.participants.count()
    
    def get_participants(self, obj):
        """Get list of participant IDs"""
        return list(obj.conversation.participants.values_list('user_id', flat=True))
    
    def get_last_message(self, obj):
        last_msg = Message.objects.filter(
            conversation=obj.conversation,
            is_deleted=False
        ).order_by('-created_at').first()
        if last_msg:
            return MessageSerializer(last_msg, context=self.context).data
        return None
    
    def get_unread_count(self, obj):
        request = self.context.get('request')
        if request and request.user:
            try:
                participant = Participant.objects.get(
                    conversation=obj.conversation,
                    user=request.user
                )
                # Calculate unread messages count
                unread_count = Message.objects.filter(
                    conversation=obj.conversation,
                    created_at__gt=participant.last_read_at,
                    is_deleted=False
                ).exclude(sender=request.user).count()
                return unread_count
            except Participant.DoesNotExist:
                return 0
        return 0

class ConversationSerializer(serializers.ModelSerializer):
    participants = ParticipantSerializer(many=True, read_only=True)
    last_message = serializers.SerializerMethodField()
    conversation_info = serializers.SerializerMethodField()  # ✅ This is defined
    last_active = serializers.SerializerMethodField()
    unread_count = serializers.SerializerMethodField()
    last_message_text = serializers.SerializerMethodField() 
    
    class Meta:
        model = Conversation
        fields = ['id', 'conversation_type', 'created_at', 'updated_at',
                  'is_active', 'participants', 'last_message', 
                  'conversation_info', 'last_active', 'unread_count','last_message_text']
    
    def get_last_message(self, obj):
        last_msg = Message.objects.filter(
            conversation=obj,
            is_deleted=False
        ).order_by('-created_at').first()
        if last_msg:
            return MessageSerializer(last_msg, context=self.context).data
        return None
    
    def get_last_message_text(self, obj):
        """Get just the text of the last message for preview"""
        last_msg = Message.objects.filter(
            conversation=obj,
            is_deleted=False
        ).order_by('-created_at').first()
        if last_msg:
            return last_msg.content
        return None
        
    def get_last_active(self, obj):
        # Get the timestamp of the last message
        last_msg = Message.objects.filter(
            conversation=obj,
            is_deleted=False
        ).order_by('-created_at').first()
        if last_msg:
            return last_msg.created_at
        return obj.updated_at
    
    def get_conversation_info(self, obj):  # ✅ FIXED METHOD NAME
        request = self.context.get('request')
        context = {'request': request}
        
        try:
            if obj.conversation_type == 'private':
                try:
                    private_chat = obj.private_chat
                    return PrivateChatSerializer(private_chat, context=context).data
                except PrivateChat.DoesNotExist:
                    return {}
            elif obj.conversation_type == 'group':
                try:
                    group_info = obj.group_info
                    return GroupSerializer(group_info, context=context).data
                except Group.DoesNotExist:
                    return {}
            elif obj.conversation_type == 'course':
                try:
                    course_chat = obj.course_chat
                    return {'name': course_chat.name}
                except CourseChat.DoesNotExist:
                    return {}
        except Exception as e:
            print(f"Error getting conversation info: {e}")
            return {}
        
        return {}
    
    def get_unread_count(self, obj):
        request = self.context.get('request')
        if request and request.user:
            try:
                participant = Participant.objects.get(
                    conversation=obj,
                    user=request.user
                )
                # Calculate unread messages count
                unread_count = Message.objects.filter(
                    conversation=obj,
                    created_at__gt=participant.last_read_at,
                    is_deleted=False
                ).exclude(sender=request.user).count()
                return unread_count
            except Participant.DoesNotExist:
                return 0
        return 0

class CreatePrivateChatSerializer(serializers.Serializer):
    other_user_id = serializers.IntegerField(required=True)
    
    def validate_other_user_id(self, value):
        try:
            user = User.objects.get(id=value)
        except User.DoesNotExist:
            raise serializers.ValidationError("User not found")
        return value

class CreateGroupSerializer(serializers.ModelSerializer):
    member_ids = serializers.ListField(
        child=serializers.IntegerField(),
        write_only=True,
        required=True
    )
    
    class Meta:
        model = Group
        fields = ['name', 'description', 'avatar', 'is_public', 'member_ids']

# messaging/serializers.py - Update JoinGroupSerializer
class JoinGroupSerializer(serializers.Serializer):
    code = serializers.CharField(max_length=20, required=True)
    
    def validate_code(self, value):
        # Convert to uppercase and ensure GRP- prefix
        value = value.strip().upper()
        if not value.startswith('GRP-'):
            raise serializers.ValidationError('Group code must start with GRP-')
        return value

class UserSearchSerializer(serializers.ModelSerializer):
    full_name = serializers.SerializerMethodField()
    
    class Meta:
        model = User
        fields = [
            'id', 
            'username', 
            'first_name', 
            'last_name', 
            'full_name',
            'matric',
            'email',
            'profile_picture',
            'is_online'
        ]
    
    def get_full_name(self, obj):
        if obj.first_name and obj.last_name:
            return f"{obj.first_name} {obj.last_name}"
        return obj.username