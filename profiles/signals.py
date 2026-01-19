# profiles/signals.py - COMPLETE SYNC SYSTEM
from django.db.models.signals import post_save, pre_save
from django.dispatch import receiver
from django.db import transaction
import logging

from registrar.models import Student, Teacher
from .models import StudentProfile, TeacherProfile

logger = logging.getLogger(__name__)

@receiver(post_save, sender=Teacher)
def create_teacher_profile(sender, instance, created, **kwargs):
    """
    Automatically create TeacherProfile when Teacher is created
    """
    if created:
        try:
            with transaction.atomic():
                TeacherProfile.objects.get_or_create(teacher=instance)
                logger.info(f"✅ Created TeacherProfile for teacher {instance.teacher_id}")
        except Exception as e:
            logger.error(f"❌ Error creating TeacherProfile: {e}")

@receiver(post_save, sender=TeacherProfile)
def sync_teacher_profile_changes(sender, instance, created, **kwargs):
    """
    Sync TeacherProfile changes to other models
    """
    if not created:
        try:
            # Profile photo sync happens automatically in save() method
            logger.info(f"✅ TeacherProfile saved for {instance.teacher.teacher_id}")
        except Exception as e:
            logger.error(f"❌ Error in profile sync signal: {e}")

# profiles/signals.py - ADD TO EXISTING FILE
@receiver(post_save, sender=Student)
def create_student_profile(sender, instance, created, **kwargs):
    """
    Automatically create StudentProfile when Student is created
    """
    if created:
        try:
            with transaction.atomic():
                StudentProfile.objects.get_or_create(student=instance)
                logger.info(f"✅ Created StudentProfile for student {instance.matricule}")
        except Exception as e:
            logger.error(f"❌ Error creating StudentProfile: {e}")