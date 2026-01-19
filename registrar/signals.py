# registrar/signals.py
from django.db.models.signals import post_save
from django.dispatch import receiver
from django.db import transaction
from django.contrib.auth import get_user_model
from .models import Student, Teacher, Dean
import logging

logger = logging.getLogger(__name__)
User = get_user_model()

DEFAULT_PASSWORD = "Catuc@2026"

@receiver(post_save, sender=Student)
def create_user_for_student(sender, instance, created, **kwargs):
    """
    Automatically create User when Student is created
    """
    if created:
        print(f"🚨 SIGNAL TRIGGERED: Creating user for Student {instance.matricule}")
        
        try:
            with transaction.atomic():
                # Check if user already exists
                if User.objects.filter(matric=instance.matricule).exists():
                    print(f"⚠️ User already exists for student {instance.matricule}")
                    return
                
                if User.objects.filter(email=instance.email).exists():
                    print(f"⚠️ Email already registered for student {instance.matricule}")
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
                
                print(f"✅ User created for student {instance.matricule}")
                print(f"   User ID: {user.id}")
                print(f"   Username: {user.username}")
                
                # Link user to student
                instance.user_account = user
                instance.save()
                
                print(f"✅ Student {instance.matricule} linked to user {user.username}")
                
        except Exception as e:
            print(f"❌ ERROR creating user for student {instance.matricule}: {e}")
            import traceback
            traceback.print_exc()


# registrar/signals.py
from django.db.models.signals import post_save, post_delete, pre_save
from django.dispatch import receiver
from django.db import transaction
from .models import Course, Student, CourseEnrollment
import logging

logger = logging.getLogger(__name__)

@receiver(post_save, sender=Course)
def auto_enroll_students_on_course_save(sender, instance, created, **kwargs):
    """
    Automatically enroll students in a course when:
    1. Course is created (created=True)
    2. Course department or level is updated
    """
    try:
        # Check if we need to update enrollments
        needs_enrollment_update = created
        
        # If not created, check if department or level changed
        if not created and hasattr(instance, '_previous_state'):
            previous = instance._previous_state
            needs_enrollment_update = (
                previous.get('department_id') != instance.department_id or
                previous.get('level') != instance.level
            )
        
        if needs_enrollment_update:
            logger.info(f"🎯 Auto-enrolling students for course: {instance.code}")
            
            # Remove old enrollments first (if department/level changed)
            if not created:
                old_enrollments = CourseEnrollment.objects.filter(course=instance)
                old_count = old_enrollments.count()
                old_enrollments.delete()
                logger.info(f"🗑️ Removed {old_count} old enrollments")
            
            # Find all students in the same department and level
            students = Student.objects.filter(
                department=instance.department,
                level=instance.level,
                is_active=True
            ).select_related('department')
            
            logger.info(f"📊 Found {students.count()} students in {instance.department.name} - Level {instance.level}")
            
            # Enroll each student
            enrollments_created = 0
            enrollments = []
            
            for student in students:
                enrollments.append(CourseEnrollment(
                    course=instance,
                    student=student,
                    is_active=True
                ))
                enrollments_created += 1
            
            # Bulk create enrollments
            if enrollments:
                CourseEnrollment.objects.bulk_create(enrollments, ignore_conflicts=True)
                logger.info(f"✅ Auto-enrolled {enrollments_created} students in {instance.code}")
            else:
                logger.info(f"⚠️ No students to enroll in {instance.code}")
                
    except Exception as e:
        logger.error(f"❌ Error auto-enrolling students for course {instance.code}: {e}")

@receiver(pre_save, sender=Course)
def store_previous_course_state(sender, instance, **kwargs):
    """
    Store previous state of course before saving to detect changes
    """
    if instance.pk:
        try:
            old_instance = Course.objects.get(pk=instance.pk)
            instance._previous_state = {
                'department_id': old_instance.department_id,
                'level': old_instance.level
            }
        except Course.DoesNotExist:
            instance._previous_state = None
    else:
        instance._previous_state = None

@receiver(post_save, sender=Student)
def auto_enroll_student_in_courses(sender, instance, created, **kwargs):
    """
    Automatically enroll a student in all matching courses when:
    1. Student is created (created=True)
    2. Student's department or level is updated
    """
    try:
        # Check if we need to update enrollments
        needs_enrollment_update = created
        
        # If not created, check if department or level changed
        if not created and hasattr(instance, '_previous_state'):
            previous = instance._previous_state
            needs_enrollment_update = (
                previous.get('department_id') != instance.department_id or
                previous.get('level') != instance.level
            )
        
        if needs_enrollment_update:
            logger.info(f"🎯 Auto-enrolling student {instance.matricule} in matching courses")
            
            # Remove old enrollments first (if department/level changed)
            if not created:
                old_enrollments = CourseEnrollment.objects.filter(student=instance)
                old_count = old_enrollments.count()
                old_enrollments.delete()
                logger.info(f"🗑️ Removed {old_count} old enrollments for student {instance.matricule}")
            
            # Find all courses matching the student's department and level
            courses = Course.objects.filter(
                department=instance.department,
                level=instance.level,
                is_active=True
            ).select_related('department')
            
            logger.info(f"📊 Found {courses.count()} courses matching {instance.department.name} - Level {instance.level}")
            
            # Enroll student in each course
            enrollments_created = 0
            enrollments = []
            
            for course in courses:
                enrollments.append(CourseEnrollment(
                    course=course,
                    student=instance,
                    is_active=True
                ))
                enrollments_created += 1
            
            # Bulk create enrollments
            if enrollments:
                CourseEnrollment.objects.bulk_create(enrollments, ignore_conflicts=True)
                logger.info(f"✅ Auto-enrolled student {instance.matricule} in {enrollments_created} courses")
            else:
                logger.info(f"⚠️ No courses to enroll student {instance.matricule} in")
                
    except Exception as e:
        logger.error(f"❌ Error auto-enrolling student {instance.matricule}: {e}")

@receiver(pre_save, sender=Student)
def store_previous_student_state(sender, instance, **kwargs):
    """
    Store previous state of student before saving to detect changes
    """
    if instance.pk:
        try:
            old_instance = Student.objects.get(pk=instance.pk)
            instance._previous_state = {
                'department_id': old_instance.department_id,
                'level': old_instance.level
            }
        except Student.DoesNotExist:
            instance._previous_state = None
    else:
        instance._previous_state = None

@receiver(post_delete, sender=Course)
def remove_enrollments_on_course_delete(sender, instance, **kwargs):
    """
    Remove all enrollments when a course is deleted
    """
    try:
        enrollments_deleted = CourseEnrollment.objects.filter(course=instance).delete()
        logger.info(f"🗑️ Removed {enrollments_deleted[0]} enrollments for deleted course {instance.code}")
    except Exception as e:
        logger.error(f"❌ Error removing enrollments for deleted course {instance.code}: {e}")

@receiver(post_delete, sender=Student)
def remove_enrollments_on_student_delete(sender, instance, **kwargs):
    """
    Remove all enrollments when a student is deleted
    """
    try:
        enrollments_deleted = CourseEnrollment.objects.filter(student=instance).delete()
        logger.info(f"🗑️ Removed {enrollments_deleted[0]} enrollments for deleted student {instance.matricule}")
    except Exception as e:
        logger.error(f"❌ Error removing enrollments for deleted student {instance.matricule}: {e}")

@receiver(post_save, sender=CourseEnrollment)
def log_enrollment_creation(sender, instance, created, **kwargs):
    """
    Log when an enrollment is created
    """
    if created:
        logger.info(f"📝 Enrollment created: {instance.student.matricule} in {instance.course.code}")