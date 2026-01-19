# studpage/models.py
from django.db import models
from django.utils import timezone

class StudentReport(models.Model):
    REPORT_TYPES = [
        ('academic', 'Academic Issue'),
        ('technical', 'Technical Problem'),
        ('facility', 'Facility Issue'),
        ('harassment', 'Harassment/Bullying'),
        ('other', 'Other'),
    ]
    
    REPORT_STATUS = [
        ('pending', 'Pending'),
        ('in_progress', 'In Progress'),
        ('resolved', 'Resolved'),
        ('closed', 'Closed'),
    ]
    
    student = models.ForeignKey('registrar.Student', on_delete=models.CASCADE, related_name='reports')
    report_type = models.CharField(max_length=20, choices=REPORT_TYPES, default='academic')
    title = models.CharField(max_length=200)
    description = models.TextField()
    
    # Related entities (optional)
    course = models.ForeignKey('registrar.Course', on_delete=models.SET_NULL, null=True, blank=True)
    teacher = models.ForeignKey('registrar.Teacher', on_delete=models.SET_NULL, null=True, blank=True)
    facility = models.CharField(max_length=100, blank=True, help_text="If reporting a facility issue")
    
    # Status tracking
    status = models.CharField(max_length=20, choices=REPORT_STATUS, default='pending')
    priority = models.IntegerField(default=3, help_text="1=High, 2=Medium, 3=Low")
    
    # Resolution
    resolved_by = models.ForeignKey('accounts.User', on_delete=models.SET_NULL, null=True, blank=True)
    resolution_notes = models.TextField(blank=True)
    resolved_at = models.DateTimeField(null=True, blank=True)
    
    # Timestamps
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['student', 'status']),
            models.Index(fields=['status', 'priority']),
        ]
    
    def __str__(self):
        return f"{self.title} - {self.student.matricule}"
    
    def mark_resolved(self, user, notes):
        self.status = 'resolved'
        self.resolved_by = user
        self.resolution_notes = notes
        self.resolved_at = timezone.now()
        self.save()
    

class ReportAttachment(models.Model):
    report = models.ForeignKey(StudentReport, on_delete=models.CASCADE, related_name='attachments')
    file = models.FileField(upload_to='report_attachments/')
    file_name = models.CharField(max_length=255)
    uploaded_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        ordering = ['-uploaded_at']
    
    def __str__(self):
        return f"Attachment for {self.report.title}"