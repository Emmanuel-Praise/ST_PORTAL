# core/models.py
from django.db import models

class BaseModel(models.Model):
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    is_active = models.BooleanField(default=True)
    
    class Meta:
        abstract = True


class Faculty(BaseModel):   # <-- inherit BaseModel
    name = models.CharField(max_length=200, unique=True)
    code = models.CharField(max_length=20, unique=True)
    
    class Meta:
        verbose_name_plural = "Faculties"
        ordering = ['name']
    
    def __str__(self):
        return f"{self.name} ({self.code})"


class Department(BaseModel):   # <-- inherit BaseModel
    name = models.CharField(max_length=200)
    code = models.CharField(max_length=20, unique=True)
    faculty = models.ForeignKey(Faculty, on_delete=models.CASCADE, related_name='departments')
    
    class Meta:
        ordering = ['faculty', 'name']
        unique_together = ['faculty', 'name']
    
    def __str__(self):
        return f"{self.name} - {self.faculty.code}"