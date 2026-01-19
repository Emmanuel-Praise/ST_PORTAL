# # course_chat/models.py - UPDATED VERSION
# from django.db import models
# from django.conf import settings
# from django.utils import timezone
# from django.utils.crypto import get_random_string
# import uuid

# class CourseChat(models.Model):
#     """Course chat room - automatically created when course is created"""
#     conversation = models.OneToOneField(
#         'messaging.Conversation', 
#         on_delete=models.CASCADE, 
#         related_name='course_chat_info'  # CHANGED: Use unique related_name
#     )
#     course = models.OneToOneField(
#         'registrar.Course', 
#         on_delete=models.CASCADE, 
#         related_name='course_chat'
#     )
#     teacher = models.ForeignKey(
#         settings.AUTH_USER_MODEL, 
#         on_delete=models.CASCADE, 
#         related_name='managed_course_chats'
#     )
#     created_at = models.DateTimeField(auto_now_add=True)
    
#     class Meta:
#         ordering = ['-created_at']
#         verbose_name = 'Course Chat'
#         verbose_name_plural = 'Course Chats'
    
#     def __str__(self):
#         return f"Course Chat: {self.course.code}"
    
#     def save(self, *args, **kwargs):
#         # Create conversation if it doesn't exist
#         from messaging.models import Conversation
        
#         if not self.conversation:
#             conversation = Conversation.objects.create(
#                 conversation_type='course'
#             )
#             self.conversation = conversation
        
#         super().save(*args, **kwargs)
        
#         # Add teacher as admin participant
#         from messaging.models import Participant
        
#         Participant.objects.get_or_create(
#             conversation=self.conversation,
#             user=self.teacher,
#             defaults={'is_admin': True}
#         )


# class CourseAnnouncement(models.Model):
#     """Announcements in course chats"""
#     ANNOUNCEMENT_TYPES = (
#         ('general', 'General Announcement'),
#         ('assignment', 'Assignment'),
#         ('exam', 'Exam'),
#         ('important', 'Important'),
#         ('resource', 'Resource'),
#     )
    
#     course_chat = models.ForeignKey(
#         CourseChat, 
#         on_delete=models.CASCADE, 
#         related_name='announcements'
#     )
#     created_by = models.ForeignKey(
#         settings.AUTH_USER_MODEL, 
#         on_delete=models.CASCADE, 
#         related_name='created_announcements'
#     )
#     title = models.CharField(max_length=200)
#     content = models.TextField()
#     announcement_type = models.CharField(max_length=20, choices=ANNOUNCEMENT_TYPES, default='general')
#     is_pinned = models.BooleanField(default=False)
#     is_important = models.BooleanField(default=False)
#     file = models.FileField(upload_to='course_announcements/%Y/%m/', blank=True, null=True)
#     created_at = models.DateTimeField(auto_now_add=True)
#     updated_at = models.DateTimeField(auto_now=True)
#     expires_at = models.DateTimeField(null=True, blank=True)
    
#     class Meta:
#         ordering = ['-is_pinned', '-created_at']
#         indexes = [
#             models.Index(fields=['course_chat', 'is_pinned', 'created_at']),
#             models.Index(fields=['created_by', 'created_at']),
#         ]
    
#     def __str__(self):
#         return f"{self.title} - {self.course_chat.course.code}"
    
#     @property
#     def is_active(self):
#         if self.expires_at:
#             return timezone.now() <= self.expires_at
#         return True


# class CourseMaterial(models.Model):
#     """Course materials shared by teachers"""
#     course_chat = models.ForeignKey(
#         CourseChat, 
#         on_delete=models.CASCADE, 
#         related_name='materials'
#     )
#     uploaded_by = models.ForeignKey(
#         settings.AUTH_USER_MODEL, 
#         on_delete=models.CASCADE, 
#         related_name='uploaded_materials'
#     )
#     title = models.CharField(max_length=200)
#     description = models.TextField(blank=True, null=True)
#     file = models.FileField(upload_to='course_materials/%Y/%m/')
#     file_size = models.IntegerField(default=0)
#     file_type = models.CharField(max_length=50, blank=True, null=True)
#     is_visible = models.BooleanField(default=True)
#     uploaded_at = models.DateTimeField(auto_now_add=True)
    
#     class Meta:
#         ordering = ['-uploaded_at']
    
#     def __str__(self):
#         return f"{self.title} - {self.course_chat.course.code}"
    
#     def save(self, *args, **kwargs):
#         if self.file:
#             self.file_size = self.file.size
#             import os
#             self.file_type = os.path.splitext(self.file.name)[1][1:].lower()
#         super().save(*args, **kwargs)


# class CourseParticipant(models.Model):
#     """Extended participant info for course chats"""
#     participant = models.OneToOneField(
#         'messaging.Participant', 
#         on_delete=models.CASCADE, 
#         related_name='course_info'
#     )
#     is_teacher = models.BooleanField(default=False)
#     joined_at = models.DateTimeField(auto_now_add=True)
    
#     class Meta:
#         ordering = ['-joined_at']
    
#     def __str__(self):
#         return f"{self.participant.user} - Course Participant"