# notifications/models.py
from django.db import models
from django.utils import timezone
from registrar.models import Student, Teacher
from assignments.models import Assignment, AssignmentSubmission

class StudentNotification(models.Model):
    """Model for student notifications"""
    NOTIFICATION_TYPES = [
        ('assignment_due', 'Assignment Due'),
        ('assignment_new', 'New Assignment'),
        ('assignment_graded', 'Assignment Graded'),
        ('announcement', 'Announcement'),
        ('event', 'Event'),
        ('report_status', 'Report Status'),
        ('system', 'System'),
    ]
    
    PRIORITY_LEVELS = [
        (1, 'Low'),
        (2, 'Medium'),
        (3, 'High'),
        (4, 'Urgent'),
    ]
    
    student = models.ForeignKey(Student, on_delete=models.CASCADE, related_name='notifications')
    notification_type = models.CharField(max_length=20, choices=NOTIFICATION_TYPES, default='system')
    priority = models.IntegerField(choices=PRIORITY_LEVELS, default=2)
    
    # Content
    title = models.CharField(max_length=200)
    message = models.TextField()
    data = models.JSONField(default=dict, blank=True)  # Store extra data like assignment_id, course_id, etc.
    
    # Assignment related (if applicable)
    assignment = models.ForeignKey(Assignment, on_delete=models.CASCADE, null=True, blank=True, related_name='notifications')
    
    # Status
    is_read = models.BooleanField(default=False)
    is_actionable = models.BooleanField(default=True)
    action_taken = models.BooleanField(default=False)
    action_text = models.CharField(max_length=100, blank=True, null=True)
    action_url = models.CharField(max_length=500, blank=True, null=True)
    
    # Metadata
    created_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField(null=True, blank=True)
    
    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['student', 'is_read']),
            models.Index(fields=['created_at']),
            models.Index(fields=['notification_type']),
        ]
    
    def __str__(self):
        return f"{self.student.matricule} - {self.title}"
    
    @property
    def is_expired(self):
        if self.expires_at:
            return timezone.now() > self.expires_at
        return False
    
    @property
    def is_active(self):
        return not self.is_read and not self.is_expired
    
    def mark_as_read(self):
        self.is_read = True
        self.save(update_fields=['is_read', 'updated_at'])
    
    def mark_action_taken(self):
        self.action_taken = True
        self.save(update_fields=['action_taken', 'updated_at'])