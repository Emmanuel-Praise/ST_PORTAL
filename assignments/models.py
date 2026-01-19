# assignments/models.py
from django.db import models
from registrar.models import Teacher, Course, Student
from core.models import Faculty

class Assignment(models.Model):
    """Model for teacher assignments"""
    course = models.ForeignKey(Course, on_delete=models.CASCADE, related_name='assignments')
    teacher = models.ForeignKey(Teacher, on_delete=models.CASCADE, related_name='assignments')
    faculty = models.ForeignKey(Faculty, on_delete=models.CASCADE, related_name='assignments')
    
    title = models.CharField(max_length=200)
    description = models.TextField()
    instructions = models.TextField(blank=True, null=True)
    total_points = models.IntegerField(default=100)
    
    # Dates
    created_at = models.DateTimeField(auto_now_add=True)
    due_date = models.DateTimeField()
    submission_deadline = models.DateTimeField(blank=True, null=True)
    
    # Status
    is_published = models.BooleanField(default=True)
    is_active = models.BooleanField(default=True)
    
    # Files
    attachment = models.FileField(upload_to='assignments/', blank=True, null=True)
    
    class Meta:
        ordering = ['-created_at']
    
    def __str__(self):
        return f"{self.course.code} - {self.title}"
    
    @property
    def is_overdue(self):
        from django.utils import timezone
        return self.due_date < timezone.now()
    
    @property
    def days_left(self):
        from django.utils import timezone
        diff = self.due_date - timezone.now()
        return diff.days if diff.days > 0 else 0
    
    @property
    def submissions_count(self):
        return self.submissions.filter(is_submitted=True).count()
    
    @property
    def pending_submissions_count(self):
        # Count students enrolled in the course who haven't submitted
        from registrar.models import CourseEnrollment
        total_students = CourseEnrollment.objects.filter(
            course=self.course, 
            is_active=True
        ).count()
        return total_students - self.submissions_count

class AssignmentSubmission(models.Model):
    """Model for student submissions"""
    assignment = models.ForeignKey(Assignment, on_delete=models.CASCADE, related_name='submissions')
    student = models.ForeignKey(Student, on_delete=models.CASCADE, related_name='assignment_submissions')
    
    # Submission
    submitted_file = models.FileField(upload_to='assignment_submissions/', blank=True, null=True)
    submission_text = models.TextField(blank=True, null=True)
    submitted_at = models.DateTimeField(blank=True, null=True)
    
    # Grading
    grade = models.DecimalField(max_digits=5, decimal_places=2, blank=True, null=True)
    points_awarded = models.IntegerField(blank=True, null=True)
    feedback = models.TextField(blank=True, null=True)
    graded_at = models.DateTimeField(blank=True, null=True)
    graded_by = models.ForeignKey(Teacher, on_delete=models.SET_NULL, blank=True, null=True)
    
    # Status
    is_submitted = models.BooleanField(default=False)
    is_late = models.BooleanField(default=False)
    is_graded = models.BooleanField(default=False)
    
    # Metadata
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        unique_together = ['assignment', 'student']
        ordering = ['-submitted_at']
    
    @property
    def is_overdue(self):
        """Check if assignment is overdue (timezone safe)"""
        try:
            from django.utils import timezone
            
            if not self.due_date:
                return False
            
            # Make sure both datetimes are aware
            if timezone.is_aware(self.due_date):
                return self.due_date < timezone.now()
            else:
                # If due_date is naive, make now naive too
                now_naive = timezone.now().replace(tzinfo=None)
                return self.due_date < now_naive
        except Exception:
            return False
    
    @property
    def days_left(self):
        """Calculate days left until due date (timezone safe)"""
        try:
            from django.utils import timezone
            
            if not self.due_date:
                return 0
            
            if timezone.is_aware(self.due_date):
                now = timezone.now()
                diff = self.due_date - now
            else:
                # If due_date is naive, make now naive too
                now_naive = timezone.now().replace(tzinfo=None)
                diff = self.due_date - now_naive
            
            if diff.days > 0:
                return diff.days
            return 0
        except Exception:
            return 0
    
    def __str__(self):
        return f"{self.student.matricule} - {self.assignment.title}"
    
    def save(self, *args, **kwargs):
        # Check if submission is late
        if self.submitted_at and self.assignment.due_date:
            self.is_late = self.submitted_at > self.assignment.due_date
        super().save(*args, **kwargs)

