# registrar/management/commands/sync_enrollments.py
from django.core.management.base import BaseCommand
from registrar.models import Course, Student, CourseEnrollment
from django.db import transaction
from django.db.models import Q

class Command(BaseCommand):
    help = 'Sync all enrollments - ensure every student is in every matching course'

    def add_arguments(self, parser):
        parser.add_argument(
            '--force',
            action='store_true',
            help='Delete all existing enrollments and recreate them',
        )

    def handle(self, *args, **options):
        force = options['force']
        
        if force:
            self.stdout.write(self.style.WARNING("⚠️ FORCE MODE - All existing enrollments will be deleted!"))
            confirm = input("Type 'YES' to continue: ")
            if confirm != 'YES':
                self.stdout.write(self.style.ERROR("❌ Operation cancelled"))
                return
            
            # Delete all enrollments
            deleted_count = CourseEnrollment.objects.all().delete()[0]
            self.stdout.write(f"🗑️ Deleted {deleted_count} existing enrollments")
        
        self.stdout.write("🔄 Syncing all enrollments...")
        
        total_created = 0
        total_courses = 0
        
        with transaction.atomic():
            # Process each course
            for course in Course.objects.filter(is_active=True):
                total_courses += 1
                self.stdout.write(f"\n📚 Processing: {course.code} - {course.name}")
                
                # Find students in the same department and level
                students = Student.objects.filter(
                    department=course.department,
                    level=course.level,
                    is_active=True
                )
                
                self.stdout.write(f"   📊 Matching students: {students.count()}")
                
                # Create enrollments (ignore conflicts for existing ones)
                enrollments = [
                    CourseEnrollment(course=course, student=student, is_active=True)
                    for student in students
                ]
                
                created = CourseEnrollment.objects.bulk_create(enrollments, ignore_conflicts=True)
                created_count = len(created)
                total_created += created_count
                
                self.stdout.write(f"   ✅ Created {created_count} new enrollments")
        
        # Final summary
        self.stdout.write(self.style.SUCCESS(f"\n🎉 SYNC COMPLETE!"))
        self.stdout.write(f"📊 Courses processed: {total_courses}")
        self.stdout.write(f"📊 New enrollments created: {total_created}")
        self.stdout.write(f"📊 Total enrollments in database: {CourseEnrollment.objects.count()}")
        
        # Check for any issues
        self._check_for_issues()

    def _check_for_issues(self):
        """Check for potential enrollment issues"""
        self.stdout.write("\n🔍 Checking for potential issues...")
        
        # Check for students without any enrollments
        students_without_enrollments = Student.objects.filter(
            is_active=True
        ).exclude(
            enrollments__is_active=True
        ).distinct()
        
        if students_without_enrollments.exists():
            self.stdout.write(self.style.WARNING(f"⚠️ Found {students_without_enrollments.count()} students without enrollments"))
            for student in students_without_enrollments[:5]:  # Show first 5
                self.stdout.write(f"   - {student.matricule}: {student.full_name} ({student.department.name} - Level {student.level})")
            if students_without_enrollments.count() > 5:
                self.stdout.write(f"   ... and {students_without_enrollments.count() - 5} more")
        
        # Check for courses without any enrollments
        courses_without_enrollments = Course.objects.filter(
            is_active=True
        ).exclude(
            enrollments__is_active=True
        ).distinct()
        
        if courses_without_enrollments.exists():
            self.stdout.write(self.style.WARNING(f"⚠️ Found {courses_without_enrollments.count()} courses without enrollments"))
            for course in courses_without_enrollments[:5]:
                self.stdout.write(f"   - {course.code}: {course.name} ({course.department.name} - Level {course.level})")
            if courses_without_enrollments.count() > 5:
                self.stdout.write(f"   ... and {courses_without_enrollments.count() - 5} more")
        
        if not students_without_enrollments.exists() and not courses_without_enrollments.exists():
            self.stdout.write(self.style.SUCCESS("✅ No issues found!"))