# messaging/management/commands/create_course_groups.py

from django.core.management.base import BaseCommand
from django.contrib.auth import get_user_model
from django.db import transaction
from django.utils import timezone
from registrar.models import Course, CourseEnrollment, Teacher, Student
from messaging.models import (
    Conversation, 
    Group, 
    Participant, 
    CourseGroup,
    Announcement
)
import logging

logger = logging.getLogger(__name__)
User = get_user_model()


class Command(BaseCommand):
    help = 'Create chat groups for all existing courses'

    def add_arguments(self, parser):
        parser.add_argument(
            '--course-ids',
            type=str,
            help='Comma-separated list of course IDs to create groups for (optional)',
        )
        parser.add_argument(
            '--force',
            action='store_true',
            help='Force create groups even if they already exist',
        )
        parser.add_argument(
            '--dry-run',
            action='store_true',
            help='Show what would be created without actually creating',
        )
        parser.add_argument(
            '--skip-announcement',
            action='store_true',
            help='Skip creating welcome announcement',
        )
        parser.add_argument(
            '--create-teacher-account',
            action='store_true',
            help='Create user account for teachers if not exists',
        )

    def handle(self, *args, **options):
        course_ids = options.get('course_ids')
        force = options.get('force')
        dry_run = options.get('dry_run')
        skip_announcement = options.get('skip_announcement')
        create_teacher_account = options.get('create_teacher_account')

        # Get courses to process
        courses = Course.objects.all()
        
        if course_ids:
            try:
                ids_list = [int(id.strip()) for id in course_ids.split(',')]
                courses = courses.filter(id__in=ids_list)
                self.stdout.write(f'Processing {len(ids_list)} specific courses...')
            except ValueError:
                self.stdout.write(self.style.ERROR('Invalid course IDs format. Use comma-separated numbers.'))
                return

        self.stdout.write(f'Found {courses.count()} courses to process')
        
        success_count = 0
        skipped_count = 0
        error_count = 0

        for course in courses:
            try:
                # Check if course group already exists
                existing_groups = CourseGroup.objects.filter(course=course, is_active=True)
                
                if existing_groups.exists() and not force:
                    self.stdout.write(
                        self.style.WARNING(f'⚠️  Course group already exists for {course.code} - {course.name}')
                    )
                    skipped_count += 1
                    continue
                
                # Find or create teacher user account
                teacher_user = self._get_or_create_teacher_user(course.teacher, create_teacher_account)
                
                if not teacher_user:
                    self.stdout.write(
                        self.style.WARNING(f'⚠️  Could not find/create user account for teacher {course.teacher.full_name} ({course.teacher.email})')
                    )
                    error_count += 1
                    continue

                if dry_run:
                    self.stdout.write(
                        self.style.SUCCESS(f'✅ [DRY RUN] Would create group for {course.code} - {course.name}')
                    )
                    success_count += 1
                    continue

                # Create course group
                result = self._create_course_group(course, teacher_user, skip_announcement)
                
                if result:
                    self.stdout.write(
                        self.style.SUCCESS(f'✅ Created group for {course.code} - {course.name} (Teacher: {teacher_user.username})')
                    )
                    success_count += 1
                else:
                    error_count += 1
                    
            except Exception as e:
                self.stdout.write(
                    self.style.ERROR(f'❌ Error creating group for {course.code}: {str(e)}')
                )
                error_count += 1

        # Summary
        self.stdout.write('\n' + '='*50)
        self.stdout.write(self.style.SUCCESS('SUMMARY'))
        self.stdout.write('='*50)
        self.stdout.write(f'Total courses processed: {courses.count()}')
        self.stdout.write(f'✅ Successfully created: {success_count}')
        self.stdout.write(f'⚠️  Skipped (already exist): {skipped_count}')
        self.stdout.write(f'❌ Errors: {error_count}')
        
        if dry_run:
            self.stdout.write(self.style.WARNING('\n⚠️  DRY RUN - No changes were made'))

    def _get_or_create_teacher_user(self, teacher, create_if_not_exists=False):
        """Find user account for teacher by email or create one"""
        try:
            # Try to find user by email
            user = User.objects.filter(email=teacher.email).first()
            
            if user:
                return user
            
            # If not found and we should create
            if create_if_not_exists:
                self.stdout.write(f'Creating user account for teacher {teacher.full_name}...')
                
                # Generate username from email
                username = teacher.email.split('@')[0]
                
                # Check if username exists
                if User.objects.filter(username=username).exists():
                    username = f"{username}_{teacher.teacher_id}"
                
                # Create user
                user = User.objects.create_user(
                    username=username,
                    email=teacher.email,
                    password='temp123',  # Default password, teacher should change
                    first_name=teacher.first_name,
                    last_name=teacher.last_name,
                    role='teacher',
                    staff_id=teacher.teacher_id,
                    is_active=True
                )
                
                self.stdout.write(f'✅ Created user account: {username}')
                return user
            
            return None
            
        except Exception as e:
            self.stdout.write(f'❌ Error finding/creating user for teacher {teacher.full_name}: {str(e)}')
            return None

    def _get_or_create_student_user(self, student, create_if_not_exists=False):
        """Find user account for student by email or matric number"""
        try:
            # Try to find user by email first
            if student.email:
                user = User.objects.filter(email=student.email).first()
                if user:
                    return user
            
            # Try to find by matric number
            user = User.objects.filter(matric=student.matricule).first()
            if user:
                return user
            
            # If not found and we should create
            if create_if_not_exists and student.email:
                self.stdout.write(f'Creating user account for student {student.full_name}...')
                
                # Generate username from email
                username = student.email.split('@')[0]
                
                # Check if username exists
                if User.objects.filter(username=username).exists():
                    username = f"{username}_{student.matricule}"
                
                # Create user
                user = User.objects.create_user(
                    username=username,
                    email=student.email,
                    password='temp123',  # Default password, student should change
                    first_name=student.first_name,
                    last_name=student.last_name,
                    role='student',
                    matric=student.matricule,
                    is_active=True
                )
                
                return user
            
            return None
            
        except Exception as e:
            self.stdout.write(f'❌ Error finding/creating user for student {student.full_name}: {str(e)}')
            return None

    def _create_course_group(self, course, teacher_user, skip_announcement=False):
        """Create a course group for a specific course"""
        try:
            with transaction.atomic():
                # Create conversation
                conversation = Conversation.objects.create(
                    conversation_type='course'
                )
                
                # Create group name and description
                group_name = f"{course.code} - {course.name}"
                group_description = f"Course chat for {course.code}: {course.name}. Teacher: {course.teacher.full_name}"
                
                # Create group
                group = Group.objects.create(
                    conversation=conversation,
                    name=group_name,
                    description=group_description,
                    creator=teacher_user,
                    is_public=False,
                    allow_join_by_code=False
                )
                
                # Add teacher as admin participant
                Participant.objects.create(
                    conversation=conversation,
                    user=teacher_user,
                    is_admin=True
                )
                
                # Get all enrolled students
                enrollments = CourseEnrollment.objects.filter(
                    course=course,
                    is_active=True
                )
                
                student_count = 0
                missing_accounts = 0
                for enrollment in enrollments:
                    student_user = self._get_or_create_student_user(enrollment.student, create_if_not_exists=False)
                    
                    if student_user:
                        Participant.objects.create(
                            conversation=conversation,
                            user=student_user,
                            is_admin=False
                        )
                        student_count += 1
                    else:
                        missing_accounts += 1
                        logger.warning(f"Student {enrollment.student.matricule} has no user account")
                
                # Create course group record
                course_group = CourseGroup.objects.create(
                    group=group,
                    course=course,
                    is_active=True
                )
                
                # Create welcome announcement (optional)
                if not skip_announcement:
                    self._create_welcome_announcement(course_group, teacher_user)
                
                # Log success
                logger.info(f"Created course group for {course.code}: {student_count} students added, {missing_accounts} missing accounts")
                
                if missing_accounts > 0:
                    self.stdout.write(
                        self.style.WARNING(f'⚠️  {missing_accounts} students have no user accounts and were not added')
                    )
                
                return {
                    'course': course.code,
                    'group_id': group.id,
                    'conversation_id': conversation.id,
                    'teacher': teacher_user.username,
                    'students_added': student_count,
                    'students_missing_accounts': missing_accounts
                }
                
        except Exception as e:
            logger.error(f"Error creating course group for {course.code}: {str(e)}")
            raise e

    def _create_welcome_announcement(self, course_group, teacher_user):
        """Create welcome announcement for the course group"""
        try:
            Announcement.objects.create(
                course_group=course_group,
                sender=teacher_user,
                title=f"Welcome to {course_group.course.code}!",
                content=(
                    f"Welcome to the official chat group for {course_group.course.code}: {course_group.course.name}.\n\n"
                    f"Teacher: {course_group.course.teacher.full_name}\n"
                    f"This group is for course announcements, discussions, and questions.\n\n"
                    f"Please keep all conversations relevant to the course."
                ),
                announcement_type='general',
                is_pinned=True,
                is_important=True
            )
            logger.info(f"Created welcome announcement for {course_group.course.code}")
        except Exception as e:
            logger.error(f"Error creating announcement for {course_group.course.code}: {str(e)}")