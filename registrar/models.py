# registrar/models.py - FIXED VERSION
from django.db import models
from django.core.validators import MinValueValidator, MaxValueValidator
from core.models import BaseModel, Faculty, Department

# REMOVE THIS LINE: from django.contrib.auth import get_user_model
# REMOVE THIS LINE: User = get_user_model()

LEVEL_CHOICES = [
    ('100', 'Level 100'),
    ('200', 'Level 200'),
    ('300', 'Level 300'),
    ('400', 'Level 400'),
    ('500', 'Level 500'),
]

class Student(BaseModel):
    matricule = models.CharField(max_length=20, unique=True, help_text="Student ID number")
    first_name = models.CharField(max_length=100)
    last_name = models.CharField(max_length=100)
    gender = models.CharField(max_length=10, choices=[
        ('M', 'Male'),
        ('F', 'Female'),
    ])
    
    email = models.EmailField(unique=True)
    phone = models.IntegerField(
        validators=[
            MinValueValidator(100000000),
            MaxValueValidator(999999999)
        ],
        help_text="9-digit phone number"
    )
    address = models.TextField(null=True, blank=True)
    faculty = models.ForeignKey(Faculty, on_delete=models.PROTECT, related_name='students')
    department = models.ForeignKey(Department, on_delete=models.PROTECT, related_name='students')
    level = models.CharField(max_length=3, choices=LEVEL_CHOICES, default='100')
    
    # FIX: Use string reference to avoid circular import
    user_account = models.OneToOneField(
        'accounts.User',  # ← STRING REFERENCE, not direct import
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='student_user_account' 
    )
    
    class Meta:
        ordering = ['matricule', 'last_name', 'first_name']
        indexes = [
            models.Index(fields=['matricule']),
            models.Index(fields=['email']),
            models.Index(fields=['faculty', 'department']),
        ]
    
    def __str__(self):
        return f"{self.matricule} - {self.first_name} {self.last_name}"
    
    @property
    def full_name(self):
        return f"{self.first_name} {self.last_name}"


class Teacher(BaseModel):
    teacher_id = models.CharField(max_length=20, unique=True, help_text="Teacher ID number")
    first_name = models.CharField(max_length=100)
    last_name = models.CharField(max_length=100)
    title = models.CharField(max_length=50, choices=[
        ('Mr', 'Mr'),
        ('Mrs', 'Mrs'),
        ('Miss', 'Miss'),
        ('Dr', 'Doctor'),
        ('Prof', 'Professor'),
    ], default='Mr')
    gender = models.CharField(max_length=10, choices=[
        ('M', 'Male'),
        ('F', 'Female'),
    ])
    
    email = models.EmailField(unique=True)
    phone = models.IntegerField(
        validators=[
            MinValueValidator(100000000),
            MaxValueValidator(999999999)
        ],
        help_text="9-digit phone number"
    )
    faculty = models.ForeignKey(Faculty, on_delete=models.PROTECT, related_name='teachers')

    class Meta:
        ordering = ['teacher_id', 'last_name', 'first_name']
        indexes = [
            models.Index(fields=['teacher_id']),
            models.Index(fields=['email']),
            models.Index(fields=['faculty']),
        ]
    
    def __str__(self):
        return f"{self.teacher_id} - {self.title} {self.first_name} {self.last_name}"
    
    @property
    def full_name(self):
        return f"{self.title} {self.first_name} {self.last_name}"


class Dean(BaseModel):
    dean_id = models.CharField(max_length=20, unique=True, help_text="Dean ID number")
    first_name = models.CharField(max_length=100)
    last_name = models.CharField(max_length=100)
    title = models.CharField(max_length=50, choices=[
        ('Dr', 'Doctor'),
        ('Prof', 'Professor'),
        ('Mr', 'Mr'),
        ('Mrs', 'Mrs'),
    ], default='Prof')
    gender = models.CharField(max_length=10, choices=[
        ('M', 'Male'),
        ('F', 'Female'),
    ])
    
    email = models.EmailField(unique=True)
    phone = models.IntegerField(
        validators=[
            MinValueValidator(100000000),
            MaxValueValidator(999999999)
        ],
        help_text="9-digit phone number"
    )
    faculty = models.OneToOneField(Faculty, on_delete=models.PROTECT, related_name='dean')

    class Meta:
        ordering = ['dean_id', 'last_name', 'first_name']
        indexes = [
            models.Index(fields=['dean_id']),
            models.Index(fields=['email']),
            models.Index(fields=['faculty']),
        ]
    
    def __str__(self):
        return f"{self.dean_id} - {self.title} {self.first_name} {self.last_name}"
    
    @property
    def full_name(self):
        return f"{self.title} {self.first_name} {self.last_name}"
    





class Course(BaseModel):
    code = models.CharField(max_length=25, unique=True, help_text="Course code (e.g. CSC101)")
    name = models.CharField(max_length=100, unique=True, help_text="Course name")
    teacher = models.ForeignKey(
        Teacher,
        on_delete=models.PROTECT,   # keep teachers safe
        related_name='courses'
    )
    department = models.ForeignKey(
        Department,
        on_delete=models.CASCADE,   # delete courses when department is deleted
        related_name='courses'
    )
    faculty = models.ForeignKey(
        Faculty,
        on_delete=models.CASCADE,   # usually keep faculty safe
        related_name='courses'
    )
    hours = models.CharField(max_length=30, help_text="Number of hours per week")
    credits = models.IntegerField(default=3, validators=[MinValueValidator(1), MaxValueValidator(10)])
    level = models.CharField(max_length=3, choices=LEVEL_CHOICES, default='100')

    semester = models.IntegerField(
        default=1,
        validators=[MinValueValidator(1), MaxValueValidator(2)],
        help_text="Semester (1 or 2)"
    )

    class Meta:
        ordering = ['code', 'name']
        indexes = [
            models.Index(fields=['code']),
            models.Index(fields=['name']),
            models.Index(fields=['faculty', 'department']),
        ]

    def __str__(self):
        return f"{self.code} - {self.name}"
    
# In registrar/models.py or create a new app
class CourseEnrollment(BaseModel):
    course = models.ForeignKey(Course, on_delete=models.CASCADE, related_name='enrollments')
    student = models.ForeignKey(Student, on_delete=models.CASCADE, related_name='enrollments')
    enrollment_date = models.DateField(auto_now_add=True)
    is_active = models.BooleanField(default=True)
    
    class Meta:
        unique_together = ['course', 'student']
        ordering = ['student__matricule']
    
    def __str__(self):
        return f"{self.student.matricule} - {self.course.code}"