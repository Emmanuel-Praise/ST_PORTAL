# profiles/models.py
from django.db import models
from django.core.validators import MinValueValidator, MaxValueValidator
from django.conf import settings
from registrar.models import Teacher

class TeacherProfile(models.Model):
    """
    Extended profile information for teachers
    """
    teacher = models.OneToOneField(
        Teacher,
        on_delete=models.CASCADE,
        related_name='extended_profile'
    )
    
    # Additional profile fields
    profile_photo = models.ImageField(
        upload_to='teacher_profiles/',
        null=True,
        blank=True,
        default='teacher_profiles/default.png'
    )
    bio = models.TextField(null=True, blank=True, help_text="Teacher's biography")
    office_hours = models.TextField(null=True, blank=True, help_text="Office hours schedule")
    research_interests = models.TextField(null=True, blank=True)
    qualifications = models.TextField(null=True, blank=True)
    website = models.URLField(null=True, blank=True)
    linkedin = models.URLField(null=True, blank=True)
    
    # Timestamps
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        ordering = ['teacher__first_name']
        verbose_name = 'Teacher Profile'
        verbose_name_plural = 'Teacher Profiles'
        
    def __str__(self):
        return f"Profile for {self.teacher.full_name}"
    def save(self, *args, **kwargs):
        """
        Override save to sync with Teacher and User models
        """
        is_new = self.pk is None
        
        # Save the profile first
        super().save(*args, **kwargs)
        
        # If profile photo was changed, sync it
        if not is_new:
            self._sync_profile_photo()
    
    def _sync_profile_photo(self):
        """
        Sync profile photo to Teacher and User models
        """
        try:
            # Sync to User model if exists
            if self.teacher.user_account:
                user = self.teacher.user_account
                if self.profile_photo:
                    user.profile_picture = self.profile_photo
                    user.save(update_fields=['profile_picture'])
                    print(f"✅ Synced profile photo to User: {user.username}")
        except Exception as e:
            print(f"❌ Error syncing profile photo: {e}")
    
    def sync_to_teacher(self, teacher_data):
        """
        Sync data to Teacher model
        """
        try:
            teacher = self.teacher
            
            # Update teacher fields if provided
            if 'first_name' in teacher_data:
                teacher.first_name = teacher_data['first_name']
            if 'last_name' in teacher_data:
                teacher.last_name = teacher_data['last_name']
            if 'email' in teacher_data:
                teacher.email = teacher_data['email']
            if 'phone' in teacher_data:
                teacher.phone = teacher_data['phone']
            
            # Save teacher
            teacher.save()
            print(f"✅ Synced data to Teacher: {teacher.teacher_id}")
            
            # Sync to User model
            self._sync_to_user(teacher_data)
            
        except Exception as e:
            print(f"❌ Error syncing to teacher: {e}")
    
    def _sync_to_user(self, teacher_data):
        """
        Sync data to User model
        """
        try:
            if self.teacher.user_account:
                user = self.teacher.user_account
                
                if 'first_name' in teacher_data:
                    user.first_name = teacher_data['first_name']
                if 'last_name' in teacher_data:
                    user.last_name = teacher_data['last_name']
                if 'email' in teacher_data:
                    user.email = teacher_data['email']
                if 'phone' in teacher_data:
                    user.phone = teacher_data['phone']
                
                user.save()
                print(f"✅ Synced data to User: {user.username}")
                
        except Exception as e:
            print(f"❌ Error syncing to user: {e}")


# profiles/models.py - FIXED VERSION
from django.db import models
from registrar.models import Student

class StudentProfile(models.Model):
    """Simple profile model"""
    student = models.OneToOneField(
        Student,
        on_delete=models.CASCADE,
        related_name='extended_profile'
    )
    
    nickname = models.CharField(max_length=100, null=True, blank=True)
    profile_photo = models.ImageField(
        upload_to='student_profiles/',
        null=True,
        blank=True
    )
    bio = models.TextField(null=True, blank=True)
    
    show_nickname_to_classmates = models.BooleanField(default=True)
    show_email_to_classmates = models.BooleanField(default=False)
    show_phone_to_classmates = models.BooleanField(default=False)
    
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        ordering = ['student__first_name']
        verbose_name = 'Student Profile'
        verbose_name_plural = 'Student Profiles'
        
    def __str__(self):
        return f"Profile for {self.student.full_name}"
    
    def save(self, *args, **kwargs):
        """Save and sync to User model"""
        super().save(*args, **kwargs)
        
        # Sync photo to User model if exists
        if self.profile_photo and self.student.user_account:
            try:
                user = self.student.user_account
                user.profile_picture = self.profile_photo
                user.save(update_fields=['profile_picture'])
                print(f"✅ Photo synced to User: {user.username}")
            except Exception as e:
                print(f"Note: Could not sync photo to User: {e}")
    
    @property
    def display_name(self):
        """Return the name to display"""
        if self.nickname and self.show_nickname_to_classmates:
            return self.nickname
        return self.student.full_name
        