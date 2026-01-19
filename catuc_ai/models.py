from django.db import models

# Create your models here.
# catuc_ai/models.py
from django.db import models
from django.utils import timezone
from datetime import timedelta
from django.conf import settings

class AIConversation(models.Model):
    """Store AI conversation sessions"""
    
    AI_TYPE_CHOICES = [
        ('code', 'Code Assistant'),
        ('chat', 'Chat Assistant'),
    ]
    
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='ai_conversations')
    ai_type = models.CharField(max_length=10, choices=AI_TYPE_CHOICES)
    title = models.CharField(max_length=255, default='New Conversation')
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    expires_at = models.DateTimeField()
    
    class Meta:
        ordering = ['-updated_at']
        indexes = [
            models.Index(fields=['user', '-updated_at']),
            models.Index(fields=['expires_at']),
        ]
    
    def save(self, *args, **kwargs):
        # Set expiration to 10 days from creation
        if not self.expires_at:
            self.expires_at = timezone.now() + timedelta(days=10)
        super().save(*args, **kwargs)
    
    def __str__(self):
        return f"{self.user.username} - {self.ai_type} - {self.title}"
    
    @classmethod
    def delete_expired_conversations(cls):
        """Delete conversations older than 10 days"""
        expired = cls.objects.filter(expires_at__lt=timezone.now())
        count = expired.count()
        expired.delete()
        return count


class AIMessage(models.Model):
    """Store individual messages in a conversation"""
    
    ROLE_CHOICES = [
        ('user', 'User'),
        ('assistant', 'Assistant'),
    ]
    
    conversation = models.ForeignKey(AIConversation, on_delete=models.CASCADE, related_name='messages')
    role = models.CharField(max_length=10, choices=ROLE_CHOICES)
    content = models.TextField()
    timestamp = models.DateTimeField(auto_now_add=True)
    tokens_used = models.IntegerField(default=0, null=True, blank=True)
    
    class Meta:
        ordering = ['timestamp']
        indexes = [
            models.Index(fields=['conversation', 'timestamp']),
        ]
    
    def __str__(self):
        return f"{self.conversation.id} - {self.role} - {self.timestamp}"