# accounts/signals.py - WITH PASSWORD HASHING
from django.db.models.signals import post_save
from django.dispatch import receiver
from django.contrib.auth import get_user_model
from django.contrib.auth.hashers import make_password
from django.db import transaction
import logging

logger = logging.getLogger(__name__)
User = get_user_model()

DEFAULT_PASSWORD = "Catuc@2026"

# accounts/signals.py - VERIFIED VERSION
from django.db.models.signals import post_save
from django.dispatch import receiver
from django.contrib.auth import get_user_model
from django.db import transaction
import logging

logger = logging.getLogger(__name__)
User = get_user_model()

DEFAULT_PASSWORD = "Catuc@2026"

@receiver(post_save, sender='registrar.Student')
def create_user_for_student(sender, instance, created, **kwargs):
    """
    Automatically create User when Student is created
    """
    if created:
        try:
            with transaction.atomic():
                # Check if user already exists
                if User.objects.filter(matric=instance.matricule).exists():
                    logger.info(f"User already exists for student {instance.matricule}")
                    return
                
                if User.objects.filter(email=instance.email).exists():
                    logger.info(f"Email already registered for student {instance.matricule}")
                    return
                
                # Create user
                user = User.objects.create_user(
                    username=instance.matricule.lower(),
                    email=instance.email,
                    password=DEFAULT_PASSWORD,
                    first_name=instance.first_name,
                    last_name=instance.last_name,
                    role='student',
                    matric=instance.matricule,
                    phone=instance.phone,
                    status='ACTIVE',
                    is_active=True
                )
                
                logger.info(f"✅ Created user for student {instance.matricule}")
                
                # Link user to student
                instance.user_account = user
                instance.save()
                
        except Exception as e:
            logger.error(f"❌ Error creating user for student {instance.matricule}: {e}")


@receiver(post_save, sender='registrar.Teacher')
def create_user_for_teacher(sender, instance, created, **kwargs):
    """Automatically create User when Teacher is created"""
    if created:
        try:
            with transaction.atomic():
                if User.objects.filter(staff_id=instance.teacher_id).exists():
                    logger.info(f"User already exists for teacher {instance.teacher_id}")
                    return
                
                username = f"tch_{instance.first_name.lower()}{instance.last_name.lower()}"
                
                # Create user with hashed password
                user = User.objects.create_user(
                    username=username,
                    email=instance.email,
                    password=DEFAULT_PASSWORD,  # Hashed automatically
                    first_name=instance.first_name,
                    last_name=instance.last_name,
                    staff_id=instance.teacher_id,
                    role='teacher',
                    phone=instance.phone,
                    status='ACTIVE',
                    is_active=True
                )
                
                logger.info(f"✅ Created user for teacher {instance.teacher_id} with password: {DEFAULT_PASSWORD}")
                
                instance.user_account = user
                instance.save()
                
        except Exception as e:
            logger.error(f"❌ Error creating user for teacher {instance.teacher_id}: {e}")



@receiver(post_save, sender='registrar.Dean')
def create_user_for_dean(sender, instance, created, **kwargs):
    """Automatically create User when Dean is created"""
    if created:
        try:
            with transaction.atomic():
                if User.objects.filter(dean_id=instance.dean_id).exists():
                    logger.info(f"User already exists for dean {instance.dean_id}")
                    return
                
                username = f"dean_{instance.first_name.lower()}{instance.last_name.lower()}"
                
                # Create user with hashed password
                user = User.objects.create_user(
                    username=username,
                    email=instance.email,
                    password=DEFAULT_PASSWORD,  # Hashed automatically
                    first_name=instance.first_name,
                    last_name=instance.last_name,
                    dean_id=instance.dean_id,
                    role='dean',
                    phone=instance.phone,
                    status='ACTIVE',
                    is_active=True
                )
                
                logger.info(f"✅ Created user for dean {instance.dean_id} with password: {DEFAULT_PASSWORD}")
                
                instance.user_account = user
                instance.save()
                
        except Exception as e:
            logger.error(f"❌ Error creating user for dean {instance.dean_id}: {e}")