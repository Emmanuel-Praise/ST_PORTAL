from django.db import models
from core.models import Faculty
from registrar.models import Teacher, Course
from accounts.models import User

class TeacherActivity(models.Model):
    """Simple activity model for clubs/sports"""
    ACTIVITY_TYPES = [
        ('sports', 'Sports'),
        ('club', 'Club'),
        ('event', 'Event'),
    ]
    
    title = models.CharField(max_length=200)
    description = models.TextField()
    activity_type = models.CharField(max_length=20, choices=ACTIVITY_TYPES, default='club')
    teacher = models.ForeignKey(Teacher, on_delete=models.CASCADE, related_name='activities')
    faculty = models.ForeignKey(Faculty, on_delete=models.CASCADE, related_name='teacher_activities')
    
    # Schedule
    day_of_week = models.CharField(max_length=20, choices=[
        ('monday', 'Monday'),
        ('tuesday', 'Tuesday'),
        ('wednesday', 'Wednesday'),
        ('thursday', 'Thursday'),
        ('friday', 'Friday'),
        ('saturday', 'Saturday'),
    ])
    start_time = models.TimeField()
    end_time = models.TimeField()
    venue = models.CharField(max_length=100)
    goal = models.CharField(max_length=200, blank=True)
    
    # Status
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        ordering = ['day_of_week', 'start_time']
        verbose_name_plural = "Teacher Activities"
    
    def __str__(self):
        return f"{self.title} - {self.teacher.full_name}"

class TeacherAnnouncement(models.Model):
    """Announcements made by teachers"""
    title = models.CharField(max_length=200)
    message = models.TextField()
    teacher = models.ForeignKey(Teacher, on_delete=models.CASCADE, related_name='announcements')
    faculty = models.ForeignKey(Faculty, on_delete=models.CASCADE, related_name='teacher_announcements')
    
    # Metadata
    is_urgent = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        ordering = ['-created_at']
    
    def __str__(self):
        return f"{self.title} - {self.teacher.full_name}"