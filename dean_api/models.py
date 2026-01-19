# dean_api/models.py (for Announcement and Timetable)
from django.db import models
from core.models import Faculty
from accounts.models import User

class Announcement(models.Model):
    title = models.CharField(max_length=200)
    message = models.TextField()
    author = models.ForeignKey(User, on_delete=models.CASCADE, related_name='announcements')
    faculty = models.ForeignKey(Faculty, on_delete=models.CASCADE, related_name='announcements')
    date_posted = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        ordering = ['-date_posted']
    
    def __str__(self):
        return f"{self.title} - {self.faculty.name}"

class Timetable(models.Model):
    DAY_CHOICES = [  
        ('Tuesday', 'Tuesday'),
        ('Wednesday', 'Wednesday'),
        ('Thursday', 'Thursday'),
        ('Friday', 'Friday'),
        ('Saturday', 'Saturday'),
    ]
    
    TIME_SLOTS = [
        ('08:00-10:00', '08:00-10:00'),
        ('10:00-12:00', '10:00-12:00'),
        ('13:00-15:00', '13:00-15:00'),
        ('15:00-17:00', '15:00-17:00'),
    ]
    
    faculty = models.ForeignKey(Faculty, on_delete=models.CASCADE, related_name='timetables')
    day = models.CharField(max_length=10, choices=DAY_CHOICES)
    time_slot = models.CharField(max_length=20, choices=TIME_SLOTS)
    hall = models.CharField(max_length=50)
    courses = models.ManyToManyField('registrar.Course', related_name='timetable_slots')
    
    class Meta:
        unique_together = ['faculty', 'day', 'time_slot', 'hall']
        ordering = ['day', 'time_slot']
    
    def __str__(self):
        return f"{self.day} {self.time_slot} - {self.faculty.name}"