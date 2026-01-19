# registrar/management/commands/fix_enrollments.py
from django.core.management.base import BaseCommand
from registrar.models import Course, Student, CourseEnrollment
from django.db import transaction
import logging

logger = logging.getLogger(__name__)

class Command(BaseCommand):
    help = 'Fix all enrollments - ensure every student is enrolled in their matching courses'

    def add_arguments(self, parser):
        parser.add_argument(
            '--course-id',
            type=int,
            help='Fix enrollments for a specific course only',
        )
        parser.add_argument(
            '--student-id',
            type=int,
            help='Fix enrollments for a specific student only',
        )
        parser.add_argument(
            '--dry-run',
            action='store_true',
            help='Show what would be done without making changes',
        )

    def handle(self, *args, **options):
        course_id = options['course_id']
        student_id = options['student_id']
        dry_run = options['dry_run']
        
        if dry_run:
            self.stdout.write(self.style.WARNING("🚧 DRY RUN MODE - No changes will be made"))
        
        if course_id:
            self._fix_course_enrollments(course_id, dry_run)
        elif student_id:
            self._fix_student_enrollments(student_id, dry_run)
        else:
            self._fix_all_enrollments(dry_run)

    def _fix_course_enrollments(self, course_id, dry_run):
        """Fix enrollments for a specific course"""
        try:
            course = Course.objects.get(id=course_id)
            self.stdout.write(f"🎯 Fixing enrollments for course: {course.code} - {course.name}")
            
            # Find matching students
            students = Student.objects.filter(
                department=course.department,
                level=course.level,
                is_active=True
            )
            
            self.stdout.write(f"📊 Found {students.count()} matching students")
            
            # Get current enrollments
            current_enrollments = set(
                CourseEnrollment.objects.filter(course=course)
                .values_list('student_id', flat=True)
            )
            
            # Calculate missing enrollments
            matching_student_ids = set(students.values_list('id', flat=True))
            missing_student_ids = matching_student_ids - current_enrollments
            extra_student_ids = current_enrollments - matching_student_ids
            
            self.stdout.write(f"➕ Missing enrollments: {len(missing_student_ids)}")
            self.stdout.write(f"➖ Extra enrollments: {len(extra_student_ids)}")
            
            if not dry_run:
                with transaction.atomic():
                    # Remove extra enrollments
                    if extra_student_ids:
                        deleted_count = CourseEnrollment.objects.filter(
                            course=course,
                            student_id__in=extra_student_ids
                        ).delete()[0]
                        self.stdout.write(f"🗑️ Removed {deleted_count} extra enrollments")
                    
                    # Add missing enrollments
                    if missing_student_ids:
                        missing_students = Student.objects.filter(id__in=missing_student_ids)
                        enrollments = [
                            CourseEnrollment(course=course, student=student, is_active=True)
                            for student in missing_students
                        ]
                        created_count = len(CourseEnrollment.objects.bulk_create(enrollments))
                        self.stdout.write(f"✅ Added {created_count} missing enrollments")
            
            self.stdout.write(self.style.SUCCESS(f"✅ Course {course.code} enrollments fixed"))
            
        except Course.DoesNotExist:
            self.stderr.write(self.style.ERROR(f"❌ Course with ID {course_id} not found"))

    def _fix_student_enrollments(self, student_id, dry_run):
        """Fix enrollments for a specific student"""
        try:
            student = Student.objects.get(id=student_id)
            self.stdout.write(f"🎯 Fixing enrollments for student: {student.matricule} - {student.full_name}")
            
            # Find matching courses
            courses = Course.objects.filter(
                department=student.department,
                level=student.level,
                is_active=True
            )
            
            self.stdout.write(f"📊 Found {courses.count()} matching courses")
            
            # Get current enrollments
            current_enrollments = set(
                CourseEnrollment.objects.filter(student=student)
                .values_list('course_id', flat=True)
            )
            
            # Calculate missing enrollments
            matching_course_ids = set(courses.values_list('id', flat=True))
            missing_course_ids = matching_course_ids - current_enrollments
            extra_course_ids = current_enrollments - matching_course_ids
            
            self.stdout.write(f"➕ Missing enrollments: {len(missing_course_ids)}")
            self.stdout.write(f"➖ Extra enrollments: {len(extra_course_ids)}")
            
            if not dry_run:
                with transaction.atomic():
                    # Remove extra enrollments
                    if extra_course_ids:
                        deleted_count = CourseEnrollment.objects.filter(
                            student=student,
                            course_id__in=extra_course_ids
                        ).delete()[0]
                        self.stdout.write(f"🗑️ Removed {deleted_count} extra enrollments")
                    
                    # Add missing enrollments
                    if missing_course_ids:
                        missing_courses = Course.objects.filter(id__in=missing_course_ids)
                        enrollments = [
                            CourseEnrollment(course=course, student=student, is_active=True)
                            for course in missing_courses
                        ]
                        created_count = len(CourseEnrollment.objects.bulk_create(enrollments))
                        self.stdout.write(f"✅ Added {created_count} missing enrollments")
            
            self.stdout.write(self.style.SUCCESS(f"✅ Student {student.matricule} enrollments fixed"))
            
        except Student.DoesNotExist:
            self.stderr.write(self.style.ERROR(f"❌ Student with ID {student_id} not found"))

    def _fix_all_enrollments(self, dry_run):
        """Fix enrollments for all courses and students"""
        self.stdout.write("🔄 Fixing all enrollments...")
        
        total_fixed_courses = 0
        total_fixed_students = 0
        
        # Fix by courses
        courses = Course.objects.filter(is_active=True)
        for course in courses:
            self.stdout.write(f"\n📚 Processing course: {course.code}")
            
            # Find matching students
            students = Student.objects.filter(
                department=course.department,
                level=course.level,
                is_active=True
            )
            
            # Get current enrollments
            current_enrollments = set(
                CourseEnrollment.objects.filter(course=course)
                .values_list('student_id', flat=True)
            )
            
            # Calculate missing enrollments
            matching_student_ids = set(students.values_list('id', flat=True))
            missing_student_ids = matching_student_ids - current_enrollments
            
            if missing_student_ids:
                total_fixed_courses += 1
                if not dry_run:
                    missing_students = Student.objects.filter(id__in=missing_student_ids)
                    enrollments = [
                        CourseEnrollment(course=course, student=student, is_active=True)
                        for student in missing_students
                    ]
                    CourseEnrollment.objects.bulk_create(enrollments, ignore_conflicts=True)
                    self.stdout.write(f"   ✅ Added {len(missing_student_ids)} enrollments")
                else:
                    self.stdout.write(f"   ⚠️ Would add {len(missing_student_ids)} enrollments (dry run)")
            else:
                self.stdout.write("   ✓ Already correct")
        
        self.stdout.write(self.style.SUCCESS(f"\n✅ Fixed {total_fixed_courses} courses"))
        
        if not dry_run:
            # Verify everything is correct
            total_enrollments = CourseEnrollment.objects.count()
            self.stdout.write(f"📊 Total enrollments in database: {total_enrollments}")