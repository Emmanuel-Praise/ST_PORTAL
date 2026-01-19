# resources/models.py - FIXED VERSION
from django.db import models
from django.utils import timezone
from registrar.models import Teacher, Course
from core.models import Faculty

class CourseResource(models.Model):
    """Model for course resources (files, links, etc.)"""
    RESOURCE_TYPES = [
        ('file', 'File Upload'),
        ('video', 'Video Link'),
        ('link', 'External Link'),
        ('document', 'Document'),
        ('presentation', 'Presentation'),
        ('other', 'Other'),
    ]
    
    course = models.ForeignKey(Course, on_delete=models.CASCADE, related_name='resources')
    teacher = models.ForeignKey(Teacher, on_delete=models.CASCADE, related_name='resources')
    faculty = models.ForeignKey(Faculty, on_delete=models.CASCADE, related_name='resources')
    
    title = models.CharField(max_length=200)
    description = models.TextField(blank=True, null=True)
    resource_type = models.CharField(max_length=20, choices=RESOURCE_TYPES, default='file')
    
    # For file uploads
    file = models.FileField(upload_to='course_resources/', blank=True, null=True)
    file_name = models.CharField(max_length=255, blank=True, null=True)
    file_size = models.BigIntegerField(default=0)  # in bytes
    
    # For links/videos
    url = models.URLField(blank=True, null=True)
    thumbnail_url = models.URLField(blank=True, null=True)
    
    # Metadata
    is_published = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        ordering = ['-created_at']
    
    def __str__(self):
        return f"{self.title} - {self.course.code}"
    
    def save(self, *args, **kwargs):
        # Auto-set faculty if not provided
        if not self.faculty_id and self.teacher:
            self.faculty = self.teacher.faculty
        elif not self.faculty_id and self.course:
            self.faculty = self.course.faculty
        
        # Set file name and size if file is uploaded
        if self.file and hasattr(self.file, 'size'):
            self.file_size = self.file.size
            if not self.file_name:
                self.file_name = self.file.name
        
        # Normalize resource_type for filtering
        if self.file and not self.url:
            # If it has a file but no URL, it's a file type resource
            # But keep the detailed type for icon display
            pass
        
        super().save(*args, **kwargs)
    
    @property
    def file_size_display(self):
        """Convert bytes to human readable format"""
        if self.file_size < 1024:
            return f"{self.file_size} B"
        elif self.file_size < 1024 * 1024:
            return f"{self.file_size / 1024:.1f} KB"
        elif self.file_size < 1024 * 1024 * 1024:
            return f"{self.file_size / (1024 * 1024):.1f} MB"
        else:
            return f"{self.file_size / (1024 * 1024 * 1024):.1f} GB"
    
    @property
    def icon_name(self):
        """Get icon name based on resource type"""
        if self.resource_type == 'video':
            return 'video'
        elif self.file_name:
            # Determine icon by file extension
            ext = self.file_name.split('.')[-1].lower() if self.file_name else ''
            if ext == 'pdf':
                return 'pdf'
            elif ext in ['doc', 'docx']:
                return 'document'
            elif ext in ['ppt', 'pptx']:
                return 'presentation'
            elif ext in ['xls', 'xlsx', 'csv']:
                return 'spreadsheet'
            elif ext in ['zip', 'rar', '7z', 'tar', 'gz']:
                return 'archive'
            elif ext in ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'svg']:
                return 'image'
            elif ext in ['mp4', 'avi', 'mov', 'wmv', 'flv']:
                return 'video'
            elif ext in ['dart', 'js', 'ts', 'py', 'java', 'cpp', 'c', 'html', 'css', 'php', 'rb', 'go']:
                return 'code'
            return 'file'
        elif self.url:
            return 'link'
        else:
            return 'file'

class VideoResource(models.Model):
    """Specialized model for video resources"""
    resource = models.OneToOneField(CourseResource, on_delete=models.CASCADE, related_name='video_details')
    
    platform = models.CharField(max_length=50, choices=[
        ('youtube', 'YouTube'),
        ('vimeo', 'Vimeo'),
        ('direct', 'Direct Link'),
        ('other', 'Other'),
    ], default='youtube')
    
    duration = models.IntegerField(blank=True, null=True, help_text="Duration in seconds")
    embed_code = models.TextField(blank=True, null=True)
    
    def __str__(self):
        return f"Video: {self.resource.title}"