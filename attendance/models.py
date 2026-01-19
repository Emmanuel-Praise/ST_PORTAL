# attendance/models.py
from django.db import models
from django.core.validators import MinValueValidator, MaxValueValidator
from registrar.models import Course, Student, Teacher
from core.models import BaseModel

class AttendanceRecord(BaseModel):
    """Model to store daily attendance records"""
    course = models.ForeignKey(Course, on_delete=models.CASCADE, related_name='attendance_records')
    teacher = models.ForeignKey(Teacher, on_delete=models.CASCADE, related_name='attendance_records')
    date = models.DateField()
    total_students = models.IntegerField(default=0)
    present_count = models.IntegerField(default=0)
    absent_count = models.IntegerField(default=0)
    percentage = models.FloatField(default=0.0)
    
    class Meta:
        ordering = ['-date']
        unique_together = ['course', 'date']
    
    def __str__(self):
        return f"{self.date} - {self.course.code}"
    
    def save(self, *args, **kwargs):
        # Calculate percentages
        if self.total_students > 0:
            self.percentage = (self.present_count / self.total_students) * 100
        else:
            self.percentage = 0.0
        
        # Calculate absent count
        self.absent_count = self.total_students - self.present_count
        
        super().save(*args, **kwargs)
    
    @property
    def attendance_percentage_display(self):
        return f"{self.percentage:.1f}%"
    
    @property
    def status_color(self):
        if self.percentage >= 75:
            return 'success'
        elif self.percentage >= 50:
            return 'warning'
        else:
            return 'danger'

class StudentAttendance(models.Model):
    """Model to store individual student attendance"""
    attendance_record = models.ForeignKey(AttendanceRecord, on_delete=models.CASCADE, related_name='student_attendances')
    student = models.ForeignKey(Student, on_delete=models.CASCADE, related_name='attendances')
    is_present = models.BooleanField(default=True)
    department = models.CharField(max_length=100)  # Cache department for filtering
    
    class Meta:
        ordering = ['student__matricule']
        unique_together = ['attendance_record', 'student']
    
    def __str__(self):
        status = "Present" if self.is_present else "Absent"
        return f"{self.student.matricule} - {status}"
    
    def save(self, *args, **kwargs):
        # Cache department
        if not self.department and self.student.department:
            self.department = self.student.department.name
        
        super().save(*args, **kwargs)