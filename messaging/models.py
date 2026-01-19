from django.db import models
from django.conf import settings
from django.utils import timezone
from django.utils.crypto import get_random_string
import uuid
from django.core.validators import FileExtensionValidator


class Conversation(models.Model):
    """Base conversation model"""
    CONVERSATION_TYPES = (
        ('private', 'Private Chat'),
        ('group', 'Group Chat'),
        ('course', 'Course Chat'),
    )
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    conversation_type = models.CharField(max_length=10, choices=CONVERSATION_TYPES)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    is_active = models.BooleanField(default=True)
    
    class Meta:
        ordering = ['-updated_at']
        indexes = [
            models.Index(fields=['conversation_type', 'updated_at']),
            models.Index(fields=['updated_at']),
        ]
    
    def __str__(self):
        return f"{self.conversation_type.title()} - {self.id}"


# Fix the other_user property in PrivateChat model

class PrivateChat(models.Model):
    """One-to-one private chat"""
    conversation = models.OneToOneField(Conversation, on_delete=models.CASCADE, related_name='private_chat')
    user1 = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='private_chats_as_user1')
    user2 = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='private_chats_as_user2')
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        unique_together = ['user1', 'user2']
        ordering = ['-created_at']
    
    def __str__(self):
        return f"Private: {self.user1} & {self.user2}"
    
    def other_user(self, current_user):
        """Get the other user in the chat"""
        if current_user == self.user1:
            return self.user2
        return self.user1
    
    # Add property for easy access in templates
    @property
    def other_user_property(self):
        """Property version for serializers"""
        # This won't work without context, but keeping for consistency
        return None


class Group(models.Model):
    """Group information"""
    conversation = models.OneToOneField(Conversation, on_delete=models.CASCADE, related_name='group_info')
    name = models.CharField(max_length=100)
    description = models.TextField(blank=True, null=True)
    code = models.CharField(max_length=20, unique=True, db_index=True)
    creator = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='created_groups')
    created_at = models.DateTimeField(auto_now_add=True)
    avatar = models.ImageField(upload_to='group_avatars/', blank=True, null=True)
    is_public = models.BooleanField(default=False)  # Can be found by code
    allow_join_by_code = models.BooleanField(default=True)
    
    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['code']),
            models.Index(fields=['creator', 'created_at']),
        ]
    
    def __str__(self):
        return f"Group: {self.name} ({self.code})"
    
    def save(self, *args, **kwargs):
        if not self.code:
            # Generate human-readable code: First 2 letters of creator + random 4 chars
            creator_initials = (self.creator.first_name[:1] + self.creator.last_name[:1]).upper()
            random_part = get_random_string(4, 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789')
            self.code = f"GRP-{creator_initials}{random_part}"
        super().save(*args, **kwargs)


class CourseChat(models.Model):
    """Course-specific chat room"""
    conversation = models.OneToOneField(Conversation, on_delete=models.CASCADE, related_name='course_chat')
    course = models.ForeignKey('registrar.Course', on_delete=models.CASCADE, related_name='chats')
    name = models.CharField(max_length=100)
    description = models.TextField(blank=True, null=True)
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        ordering = ['-created_at']
    
    def __str__(self):
        return f"Course Chat: {self.name}"


class Participant(models.Model):
    """User participation in a conversation"""
    conversation = models.ForeignKey(Conversation, on_delete=models.CASCADE, related_name='participants')
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='conversations')
    joined_at = models.DateTimeField(auto_now_add=True)
    last_read_at = models.DateTimeField(auto_now_add=True)
    is_admin = models.BooleanField(default=False)
    is_blocked = models.BooleanField(default=False)
    blocked_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True, related_name='blocked_users')
    blocked_at = models.DateTimeField(null=True, blank=True)
    
    class Meta:
        unique_together = ['conversation', 'user']
        ordering = ['-joined_at']
        indexes = [
            models.Index(fields=['conversation', 'user']),
            models.Index(fields=['user', 'last_read_at']),
        ]
    
    def __str__(self):
        return f"{self.user} in {self.conversation}"
    
    @property
    def unread_count(self):
        """Count unread messages"""
        from .models import Message
        last_message = Message.objects.filter(
            conversation=self.conversation,
            created_at__gt=self.last_read_at
        ).first()
        
        if last_message:
            return Message.objects.filter(
                conversation=self.conversation,
                created_at__gt=self.last_read_at
            ).count()
        return 0


# In models.py - Add these fields to Message model
class Message(models.Model):
    MESSAGE_TYPES = (
        ('text', 'Text'),
        ('image', 'Image'),
        ('file', 'File'),
        ('audio', 'Audio'),
    )
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    conversation = models.ForeignKey(Conversation, on_delete=models.CASCADE, related_name='messages')
    sender = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='sent_messages')
    message_type = models.CharField(max_length=10, choices=MESSAGE_TYPES, default='text')
    content = models.TextField()
    file = models.FileField(
        upload_to='messages/%Y/%m/',
        blank=True, 
        null=True,
        validators=[FileExtensionValidator(
            allowed_extensions=['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp', 
                              'mp4', 'mov', 'avi', 'mkv', 'webm',
                              'pdf', 'doc', 'docx', 'txt', 'ppt', 'pptx', 'xls', 'xlsx',
                              'mp3', 'wav', 'ogg', 'm4a']
        )]
    )
    file_size = models.IntegerField(default=0)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    is_deleted = models.BooleanField(default=False)
    deleted_at = models.DateTimeField(null=True, blank=True)
    deleted_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True, related_name='deleted_messages')
    
    # Add these new fields
    delivered_at = models.DateTimeField(null=True, blank=True)
    
    class Meta:
        ordering = ['created_at']
        indexes = [
            models.Index(fields=['conversation', 'created_at']),
            models.Index(fields=['sender', 'created_at']),
            models.Index(fields=['created_at']),
        ]
    
    def __str__(self):
        return f"{self.sender}: {self.content[:50]}"
    
    def delete_message(self, user):
        self.is_deleted = True
        self.deleted_at = timezone.now()
        self.deleted_by = user
        self.save()
    
    @property
    def is_read_by_recipient(self):
        """Check if the recipient has read this message (for private chats)"""
        # For private chats, check if the other user has read it
        if self.conversation.conversation_type == 'private':
            try:
                private_chat = self.conversation.private_chat
                # Determine who the recipient is
                recipient = private_chat.user2 if private_chat.user1 == self.sender else private_chat.user1
                return MessageReadReceipt.objects.filter(
                    message=self,
                    user=recipient
                ).exists()
            except PrivateChat.DoesNotExist:
                return False
        # For groups, we can't easily determine "read by recipient"
        return False
    
    @property
    def is_delivered(self):
        """Check if message has been delivered"""
        return self.delivered_at is not None
    
    def mark_as_delivered(self):
        """Mark message as delivered"""
        if not self.delivered_at:
            self.delivered_at = timezone.now()
            self.save()


class MessageReadReceipt(models.Model):
    """Track who has read which messages"""
    message = models.ForeignKey(Message, on_delete=models.CASCADE, related_name='read_receipts')
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='read_messages')
    read_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        unique_together = ['message', 'user']
        ordering = ['-read_at']
    
    def __str__(self):
        return f"{self.user} read at {self.read_at}"