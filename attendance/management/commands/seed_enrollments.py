# attendance/management/commands/seed_enrollments.py
from django.core.management.base import BaseCommand
from registrar.models import Course, Student, CourseEnrollment
from django.db import transaction

class Command(BaseCommand):
    help = 'Enroll all students in all courses of their department and level'

    def handle(self, *args, **options):
        self.stdout.write('🚀 Starting to enroll students in courses...')
        
        # Get all courses
        courses = Course.objects.all()
        
        total_enrollments = 0
        total_created = 0
        
        with transaction.atomic():
            for course in courses:
                self.stdout.write(f'\n📚 Processing course: {course.code} - {course.name}')
                
                # Find students in the same department and level as the course
                students = Student.objects.filter(
                    department=course.department,
                    level=course.level
                )
                
                self.stdout.write(f'   Found {students.count()} students matching department and level')
                
                for student in students:
                    total_enrollments += 1
                    
                    # Check if enrollment already exists
                    if not CourseEnrollment.objects.filter(
                        course=course,
                        student=student
                    ).exists():
                        
                        # Create enrollment
                        CourseEnrollment.objects.create(
                            course=course,
                            student=student,
                            is_active=True
                        )
                        total_created += 1
                        self.stdout.write(f'   ✓ Enrolled {student.matricule} in {course.code}')
        
        self.stdout.write(f'\n✅ Done! Processed {total_enrollments} student-course pairs')
        self.stdout.write(f'✅ Created {total_created} new enrollments')