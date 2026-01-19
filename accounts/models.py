from django.contrib.auth.models import AbstractUser
from django.db import models
from django.core.validators import MinValueValidator, MaxValueValidator
from django.contrib.auth.hashers import make_password
from django.utils import timezone
# from registrar.models import Student, Teacher, Dean
import random
import string

# ========== MAIN USER MODEL ==========
class User(AbstractUser):
    ROLE_CHOICES = [
        ('student', 'Student'),
        ('teacher', 'Teacher'),
        ('dean', 'Dean'),
        ('registrar', 'Registrar'),
        ('stud_affairs', 'Student Affairs'),

    ]

    STATUS_CHOICES = [
        ('PENDING', 'Pending'),
        ('APPROVED', 'Approved'),
        ('REJECTED', 'Rejected'),
        ('ACTIVE', 'Active'),
        ('INACTIVE', 'Inactive'),
    ]

    

    role = models.CharField(max_length=20, choices=ROLE_CHOICES)
    matric = models.CharField(max_length=50, null=True, blank=True, unique=True)
    staff_id = models.CharField(max_length=50, null=True, blank=True, unique=True)
    dean_id = models.CharField(max_length=50, null=True, blank=True, unique=True)
    
    phone = models.IntegerField(
        null=True,
        blank=True,
        validators=[
            MinValueValidator(100000000),
            MaxValueValidator(999999999)
        ]
    )
    
    is_online = models.BooleanField(default=False)
    last_seen = models.DateTimeField(auto_now=True)
    messaging_privacy = models.CharField(
        max_length=20, 
        choices=[
            ('everyone', 'Everyone can message me'),
            ('contacts', 'Only my contacts'),
            ('nobody', 'Nobody can message me'),
        ], 
        default='everyone'
    )

    # Status fields for registration approval
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='PENDING')
    approved_by = models.ForeignKey('self', on_delete=models.SET_NULL, null=True, blank=True)
    approved_at = models.DateTimeField(null=True, blank=True)
    rejection_reason = models.TextField(null=True, blank=True)
    
    student_profile = models.OneToOneField(
        'registrar.Student',
        on_delete=models.SET_NULL, 
        null=True, 
        blank=True, 
        related_name='linked_user_account'  # ← CHANGE THIS
    )
    teacher_profile = models.OneToOneField(
        'registrar.Teacher',
        on_delete=models.SET_NULL, 
        null=True, 
        blank=True, 
        related_name='linked_user_account'  # ← CHANGE THIS
    )
    dean_profile = models.OneToOneField(
        'registrar.Dean',
        on_delete=models.SET_NULL, 
        null=True, 
        blank=True, 
        related_name='linked_user_account'  # ← CHANGE THIS
    )
    
    # Additional fields
    date_of_birth = models.DateField(null=True, blank=True)
    profile_picture = models.ImageField(
        upload_to='profile_pictures/', 
        null=True, 
        blank=True,
        default='profile_pictures/default.png'
    )
    
    class Meta:
        ordering = ['-date_joined']
        indexes = [
            models.Index(fields=['username']),
            models.Index(fields=['email']),
            models.Index(fields=['role']),
            models.Index(fields=['matric']),
            models.Index(fields=['staff_id']),
            models.Index(fields=['dean_id']),
        ]
        verbose_name = 'User'
        verbose_name_plural = 'Users'
    
    def __str__(self):
        if self.first_name and self.last_name:
            return f"{self.get_full_name()} ({self.role})"
        return f"{self.username} ({self.role})"
    
    @property
    def full_name(self):
        """Return full name if available, otherwise username"""
        if self.first_name and self.last_name:
            return f"{self.first_name} {self.last_name}"
        return self.username
    
    @property
    def profile_id(self):
        """Return the appropriate ID based on role"""
        if self.role == 'student':
            return self.matric
        elif self.role == 'teacher':
            return self.staff_id
        elif self.role == 'dean':
            return self.dean_id
        return None
    
    @property
    def profile(self):
        """Return the profile object based on role"""
        if self.role == 'student':
            return self.student_profile
        elif self.role == 'teacher':
            return self.teacher_profile
        elif self.role == 'dean':
            return self.dean_profile
        return None
    
    def can_receive_message_from(self, other_user):
        """Check if this user can receive messages from another user"""
        if self.messaging_privacy == 'nobody':
            return False
        elif self.messaging_privacy == 'contacts':
            # Check if they have a conversation
            from messaging.models import PrivateChat
            return PrivateChat.objects.filter(
                models.Q(user1=self, user2=other_user) | 
                models.Q(user1=other_user, user2=self)
            ).exists()
        return True

# ========== PRE-REGISTERED MATRICULES ==========
class PreRegisteredMatricule(models.Model):
    """List of pre-approved matricule numbers for auto-approval"""
    matricule = models.CharField(max_length=20, unique=True)
    is_used = models.BooleanField(default=False)   # <-- Add this field
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['matricule']

    def __str__(self):
        status = "✓ Used" if self.is_used else "○ Available"
        return f"{self.matricule} - {status}"

    def mark_as_used(self):
        """Mark this matricule as used"""
        self.is_used = True
        self.save()

# ========== PENDING REGISTRATION REQUESTS ==========
class StudentRegistrationRequest(models.Model):
    """For students NOT in pre-registered list - requires admin approval"""
    STATUS_CHOICES = [
        ('PENDING', 'Pending Review'),
        ('APPROVED', 'Approved'),
        ('REJECTED', 'Rejected'),
        ('PROCESSED', 'Processed'),
    ]
    
    # Student information
    matricule = models.CharField(max_length=20, unique=True)
    first_name = models.CharField(max_length=100)
    last_name = models.CharField(max_length=100)
    full_name = models.CharField(max_length=200)  # Added: Full name as on birth certificate
    gender = models.CharField(max_length=10, choices=[
        ('M', 'Male'),
        ('F', 'Female'),
    ])
    email = models.EmailField()
    phone = models.IntegerField()
    address = models.TextField()
    
    # Academic information
    faculty_id = models.IntegerField()
    department_id = models.IntegerField()
    level = models.CharField(max_length=3, choices=[
        ('100', 'Level 100'),
        ('200', 'Level 200'),
        ('300', 'Level 300'),
        ('400', 'Level 400'),
        ('500', 'Level 500'),
    ], default='100')
    
    # Registration type
    registration_type = models.CharField(max_length=10, choices=[
        ('old', 'Old Student'),
        ('new', 'New Student'),
    ], default='old')
    
    # Password (stored for when approved)
    password = models.CharField(max_length=100, null=True, blank=True)
    
    # Status tracking
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='PENDING')
    submitted_at = models.DateTimeField(auto_now_add=True)
    reviewed_by = models.ForeignKey(User, on_delete=models.SET_NULL, null=True, blank=True, related_name='reviewed_requests')
    reviewed_at = models.DateTimeField(null=True, blank=True)
    rejection_reason = models.TextField(null=True, blank=True)
    notes = models.TextField(null=True, blank=True)
    
    # Auto-generated fields after approval
    generated_password = models.CharField(max_length=100, null=True, blank=True)
    user_account = models.OneToOneField(User, on_delete=models.SET_NULL, null=True, blank=True, related_name='registration_request')
    processed_at = models.DateTimeField(null=True, blank=True)
    
    class Meta:
        ordering = ['-submitted_at']
    
    def __str__(self):
        return f"{self.matricule} - {self.first_name} {self.last_name} ({self.status})"
# ========== OLD MODELS (Keep for backward compatibility) ==========
class PreRegisteredID(models.Model):
    ROLE_CHOICES = [
        ('student', 'Student'),
        ('teacher', 'Teacher'),
        ('dean', 'Dean'),
    ]

    role = models.CharField(max_length=20, choices=ROLE_CHOICES)
    role_id = models.CharField(max_length=20, unique=True, help_text="Matricule, Teacher ID, or Dean ID")
    is_used = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    used_at = models.DateTimeField(null=True, blank=True)
    
    class Meta:
        ordering = ['-created_at', 'role']
        indexes = [
            models.Index(fields=['role', 'is_used']),
            models.Index(fields=['role_id']),
        ]
        verbose_name = 'Pre-Registered ID'
        verbose_name_plural = 'Pre-Registered IDs'
    
    def __str__(self):
        status = "✓ Used" if self.is_used else "○ Available"
        return f"{self.role}: {self.role_id} ({status})"
    
    def mark_as_used(self):
        """Mark this ID as used"""
        from django.utils import timezone
        self.is_used = True
        self.used_at = timezone.now()
        self.save()


class UserActivityLog(models.Model):
    """Log user activities for auditing"""
    ACTION_CHOICES = [
        ('login', 'User Login'),
        ('logout', 'User Logout'),
        ('password_change', 'Password Change'),
        ('profile_update', 'Profile Update'),
        ('password_reset', 'Password Reset Request'),
    ]
    
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='activity_logs')
    action = models.CharField(max_length=50, choices=ACTION_CHOICES)
    ip_address = models.GenericIPAddressField(null=True, blank=True)
    user_agent = models.TextField(null=True, blank=True)
    timestamp = models.DateTimeField(auto_now_add=True)
    details = models.JSONField(null=True, blank=True, help_text="Additional details about the activity")
    
    class Meta:
        ordering = ['-timestamp']
        indexes = [
            models.Index(fields=['user', 'timestamp']),
            models.Index(fields=['action', 'timestamp']),
        ]
        verbose_name = 'User Activity Log'
        verbose_name_plural = 'User Activity Logs'
    
    def __str__(self):
        return f"{self.user.username} - {self.action} at {self.timestamp}"


class PasswordResetToken(models.Model):
    """Store password reset tokens"""
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='reset_tokens')
    token = models.CharField(max_length=100, unique=True)
    created_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField()
    is_used = models.BooleanField(default=False)
    
    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['token']),
            models.Index(fields=['user', 'is_used']),
        ]
    
    def __str__(self):
        status = "used" if self.is_used else "active"
        return f"Reset token for {self.user.username} ({status})"
    
    def is_valid(self):
        """Check if token is still valid"""
        from django.utils import timezone
        return not self.is_used and timezone.now() < self.expires_at
    
























































        # faculty_code = models.CharField(max_length=10)
    # department_code = models.CharField(max_length=10)
    # level = models.CharField(max_length=3, choices=[
    #     ('100', 'Level 100'),
    #     ('200', 'Level 200'),
    #     ('300', 'Level 300'),
    #     ('400', 'Level 400'),
    #     ('500', 'Level 500'),
    # ], default='100')
    # is_used = models.BooleanField(default=False)