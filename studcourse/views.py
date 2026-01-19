# studcourse/views.py
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from django.db.models import Q
from registrar.models import Course, CourseEnrollment, Student
from accounts.models import User
from .serializers import CourseSerializer, CourseDetailSerializer





@api_view(['GET'])
def get_student_courses(request):
    """Get all courses for a specific student using matricule"""
    try:
        # Get matricule from query parameters or request data
        matricule = request.GET.get('matricule') or request.data.get('matricule')
        
        if not matricule:
            return Response(
                {'error': 'Matricule is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        print(f"🔍 Fetching courses for student: {matricule}")
        
        # Find the student
        try:
            student = Student.objects.get(matricule=matricule)
        except Student.DoesNotExist:
            return Response(
                {'error': f'Student with matricule {matricule} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Get active course enrollments
        enrollments = CourseEnrollment.objects.filter(
            student=student,
            is_active=True
        ).select_related('course', 'course__teacher', 'course__department', 'course__faculty')
        
        # Extract courses
        courses = [enrollment.course for enrollment in enrollments]
        
        # Serialize
        serializer = CourseSerializer(courses, many=True, context={'request': request})
        
        return Response({
            'success': True,
            'count': len(courses),
            'courses': serializer.data,
            'student': {
                'matricule': student.matricule,
                'full_name': student.full_name,
                'level': student.level,
                'email': student.email,
                'department': student.department.name if student.department else None,
                'faculty': student.faculty.name if student.faculty else None,
            }
        })
        
    except Exception as e:
        print(f'❌ Error in get_student_courses: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def get_course_detail(request, course_id):
    """Get detailed information for a specific course"""
    try:
        # Get matricule from query parameters
        matricule = request.GET.get('matricule')
        
        if not matricule:
            return Response(
                {'error': 'Matricule is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        print(f"🔍 Getting course {course_id} for student: {matricule}")
        
        # Find the student
        try:
            student = Student.objects.get(matricule=matricule)
        except Student.DoesNotExist:
            return Response(
                {'error': f'Student with matricule {matricule} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Get the course
        try:
            course = Course.objects.get(id=course_id)
        except Course.DoesNotExist:
            return Response(
                {'error': f'Course with ID {course_id} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Check if student is enrolled
        try:
            enrollment = CourseEnrollment.objects.get(
                course=course, 
                student=student, 
                is_active=True
            )
        except CourseEnrollment.DoesNotExist:
            return Response(
                {'error': 'You are not enrolled in this course'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Serialize
        serializer = CourseDetailSerializer(course, context={'request': request})
        
        return Response({
            'success': True,
            'course': serializer.data,
            'enrollment': {
                'enrollment_date': enrollment.enrollment_date,
                'is_active': enrollment.is_active,
            },
            'student': {
                'matricule': student.matricule,
                'full_name': student.full_name,
            }
        })
        
    except Exception as e:
        print(f'❌ Error in get_course_detail: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def search_courses(request):
    """Search courses by code or name"""
    try:
        query = request.GET.get('q', '').strip()
        
        if not query or len(query) < 2:
            return Response({
                'success': True,
                'count': 0,
                'courses': [],
                'message': 'Search query too short'
            })
        
        # Search in course code or name
        courses = Course.objects.filter(
            Q(code__icontains=query) | 
            Q(name__icontains=query)
        ).select_related('teacher', 'department', 'faculty')[:20]  # Limit results
        
        serializer = CourseSerializer(courses, many=True, context={'request': request})
        
        return Response({
            'success': True,
            'count': courses.count(),
            'query': query,
            'courses': serializer.data
        })
        
    except Exception as e:
        print(f'❌ Error in search_courses: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def api_status(request):
    """Check API status"""
    return Response({
        'status': 'online',
        'service': 'studcourse',
        'timestamp': timezone.now().isoformat(),
        'endpoints': [
            'GET /courses/?matricule=MAT123 - Get student courses',
            'GET /courses/<id>/?matricule=MAT123 - Get course details',
            'GET /search/?q=query - Search courses',
            'GET /status/ - API status',
        ]
    })


@api_view(['GET'])
def test_student_courses(request):
    """Test endpoint to see if student exists and get sample courses"""
    matricule = request.GET.get('matricule', 'STUDENT001')  # Test with default
    
    try:
        student = Student.objects.get(matricule=matricule)
        enrollments = CourseEnrollment.objects.filter(student=student).count()
        
        return Response({
            'student_found': True,
            'matricule': student.matricule,
            'name': student.full_name,
            'enrollments_count': enrollments,
            'message': f'Student {matricule} exists with {enrollments} course(s)'
        })
    except Student.DoesNotExist:
        # List available students for testing
        students = Student.objects.all()[:5]
        return Response({
            'student_found': False,
            'searched_matricule': matricule,
            'available_students': [
                {'matricule': s.matricule, 'name': s.full_name}
                for s in students
            ],
            'message': f'Student {matricule} not found. Try one of the available students.'
        })
    



# studcourse/views.py - ADD THESE VIEWS FOR ASSIGNMENTS
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from django.db.models import Q
from assignments.models import Assignment, AssignmentSubmission
from datetime import datetime
import json


@api_view(['GET'])
def get_course_assignments(request, course_id):
    """Get all assignments for a specific course for the student"""
    try:
        # Get matricule from query parameters
        matricule = request.GET.get('matricule')
        
        if not matricule:
            return Response(
                {'error': 'Matricule is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        print(f"📝 Getting assignments for course {course_id}, student {matricule}")
        
        from registrar.models import Student, Course
        
        # Get student
        try:
            student = Student.objects.get(matricule=matricule)
        except Student.DoesNotExist:
            return Response(
                {'error': f'Student with matricule {matricule} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Get course
        try:
            course = Course.objects.get(id=course_id)
        except Course.DoesNotExist:
            return Response(
                {'error': f'Course with ID {course_id} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Check enrollment
        from registrar.models import CourseEnrollment
        is_enrolled = CourseEnrollment.objects.filter(
            course=course,
            student=student,
            is_active=True
        ).exists()
        
        if not is_enrolled:
            return Response(
                {'error': 'You are not enrolled in this course'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Get all published assignments for this course
        assignments = Assignment.objects.filter(
            course=course,
            is_published=True,
            is_active=True
        ).order_by('-due_date')
        
        # Get student's submissions
        submissions = AssignmentSubmission.objects.filter(
            assignment__in=assignments,
            student=student
        )
        
        # Create a mapping of assignment to submission
        submission_map = {sub.assignment_id: sub for sub in submissions}
        
        # FIXED: Use Django's timezone correctly
        from django.utils import timezone
        now = timezone.now()  # This already returns timezone-aware datetime
        
        # Process assignments
        assignments_data = []
        for assignment in assignments:
            submission = submission_map.get(assignment.id)
            
            # Determine status
            if submission and submission.is_graded:
                status_str = 'graded'
            elif submission and submission.is_submitted:
                status_str = 'submitted'
            elif assignment.due_date < now:
                status_str = 'overdue'
            else:
                status_str = 'pending'
            
            assignments_data.append({
                'id': assignment.id,
                'title': assignment.title,
                'description': assignment.description,
                'instructions': assignment.instructions or '',
                'due_date': assignment.due_date.isoformat(),
                'total_points': assignment.total_points,
                'created_at': assignment.created_at.isoformat(),
                'is_overdue': assignment.due_date < now,  # Simple boolean check
                'days_left': max(0, (assignment.due_date - now).days) if assignment.due_date > now else 0,
                
                # Submission info if exists
                'submission': {
                    'id': submission.id if submission else None,
                    'is_submitted': submission.is_submitted if submission else False,
                    'submitted_at': submission.submitted_at.isoformat() if submission and submission.submitted_at else None,
                    'grade': float(submission.grade) if submission and submission.grade else None,
                    'points_awarded': submission.points_awarded,
                    'feedback': submission.feedback,
                    'is_graded': submission.is_graded if submission else False,
                    'is_late': submission.is_late if submission else False,
                } if submission else None,
                
                'status': status_str,
                'course_info': {
                    'id': course.id,
                    'code': course.code,
                    'name': course.name,
                },
                'teacher_info': {
                    'id': assignment.teacher.id,
                    'teacher_id': assignment.teacher.teacher_id,
                    'name': assignment.teacher.full_name,
                    'email': assignment.teacher.email,
                }
            })
        
        return Response({
            'success': True,
            'course': {
                'id': course.id,
                'code': course.code,
                'name': course.name,
            },
            'assignments': assignments_data,
            'counts': {
                'total': len(assignments_data),
                'pending': len([a for a in assignments_data if a['status'] == 'pending']),
                'overdue': len([a for a in assignments_data if a['status'] == 'overdue']),
                'submitted': len([a for a in assignments_data if a['status'] == 'submitted']),
                'graded': len([a for a in assignments_data if a['status'] == 'graded']),
            },
            'student': {
                'matricule': student.matricule,
                'name': student.full_name,
            }
        })
        
    except Exception as e:
        print(f'❌ Error getting assignments: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['POST'])
def submit_assignment(request, assignment_id):
    """Submit an assignment"""
    try:
        # Get matricule from request data
        matricule = request.data.get('matricule')
        if not matricule:
            return Response(
                {'error': 'Matricule is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        print(f"📤 Submitting assignment {assignment_id} for student {matricule}")
        
        from registrar.models import Student
        
        # Get student
        try:
            student = Student.objects.get(matricule=matricule)
        except Student.DoesNotExist:
            return Response(
                {'error': f'Student with matricule {matricule} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Get assignment
        try:
            assignment = Assignment.objects.get(id=assignment_id)
        except Assignment.DoesNotExist:
            return Response(
                {'error': f'Assignment with ID {assignment_id} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Check if assignment is still open
        from django.utils import timezone
        if assignment.due_date < timezone.now():
            return Response(
                {'error': 'Assignment deadline has passed'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Check if already submitted
        existing_submission = AssignmentSubmission.objects.filter(
            assignment=assignment,
            student=student
        ).first()
        
        if existing_submission and existing_submission.is_submitted:
            return Response(
                {'error': 'Assignment already submitted'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Create or update submission
        if existing_submission:
            submission = existing_submission
        else:
            submission = AssignmentSubmission(assignment=assignment, student=student)
        
        # Handle file upload if present
        if 'file' in request.FILES:
            submission.submitted_file = request.FILES['file']
        
        # Handle text submission
        submission_text = request.data.get('submission_text')
        if submission_text:
            submission.submission_text = submission_text
        
        # Update submission info
        submission.is_submitted = True
        submission.submitted_at = timezone.now()
        
        # Check if submission is late
        submission.is_late = submission.submitted_at > assignment.due_date
        
        submission.save()
        
        return Response({
            'success': True,
            'message': 'Assignment submitted successfully',
            'submission': {
                'id': submission.id,
                'assignment_id': assignment.id,
                'assignment_title': assignment.title,
                'submitted_at': submission.submitted_at.isoformat(),
                'is_late': submission.is_late,
                'grade': float(submission.grade) if submission.grade else None,
                'is_graded': submission.is_graded,
            }
        })
        
    except Exception as e:
        print(f'❌ Error submitting assignment: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def get_assignment_detail(request, assignment_id):
    """Get detailed information about a specific assignment"""
    try:
        matricule = request.GET.get('matricule')
        if not matricule:
            return Response(
                {'error': 'Matricule is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        from registrar.models import Student
        
        # Get student
        try:
            student = Student.objects.get(matricule=matricule)
        except Student.DoesNotExist:
            return Response(
                {'error': f'Student with matricule {matricule} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Get assignment
        try:
            assignment = Assignment.objects.get(id=assignment_id)
        except Assignment.DoesNotExist:
            return Response(
                {'error': f'Assignment with ID {assignment_id} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Get submission if exists
        submission = AssignmentSubmission.objects.filter(
            assignment=assignment,
            student=student
        ).first()
        
        # from django.utils import timezone
        now = timezone.now()
        
        # Build response
        assignment_data = {
            'id': assignment.id,
            'title': assignment.title,
            'description': assignment.description,
            'instructions': assignment.instructions or '',
            'due_date': assignment.due_date.isoformat(),
            'total_points': assignment.total_points,
            'created_at': assignment.created_at.isoformat(),
            'is_published': assignment.is_published,
            'is_active': assignment.is_active,
            'is_overdue': assignment.is_overdue,
            'days_left': assignment.days_left,
            'attachment_url': request.build_absolute_uri(assignment.attachment.url) if assignment.attachment else None,
            
            'course': {
                'id': assignment.course.id,
                'code': assignment.course.code,
                'name': assignment.course.name,
            },
            'teacher': {
                'id': assignment.teacher.id,
                'teacher_id': assignment.teacher.teacher_id,
                'name': assignment.teacher.full_name,
                'email': assignment.teacher.email,
            },
            'submission': None,
            'can_submit': assignment.due_date > now and not (submission and submission.is_submitted),
        }
        
        if submission:
            assignment_data['submission'] = {
                'id': submission.id,
                'is_submitted': submission.is_submitted,
                'submitted_at': submission.submitted_at.isoformat() if submission.submitted_at else None,
                'grade': float(submission.grade) if submission.grade else None,
                'points_awarded': submission.points_awarded,
                'feedback': submission.feedback,
                'is_graded': submission.is_graded,
                'is_late': submission.is_late,
                'submitted_file_url': request.build_absolute_uri(submission.submitted_file.url) if submission.submitted_file else None,
                'submission_text': submission.submission_text,
            }
        
        return Response({
            'success': True,
            'assignment': assignment_data,
            'student': {
                'matricule': student.matricule,
                'name': student.full_name,
            }
        })
        
    except Exception as e:
        print(f'❌ Error getting assignment details: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
    

# studcourse/views.py - ADD THESE ATTENDANCE VIEWS
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from datetime import datetime, timedelta
import json

@api_view(['GET'])
def get_course_attendance(request, course_id):
    """Get attendance records for a specific course for the student"""
    try:
        # Get matricule from query parameters
        matricule = request.GET.get('matricule')
        
        if not matricule:
            return Response(
                {'error': 'Matricule is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        print(f"📊 Getting attendance for course {course_id}, student {matricule}")
        
        from registrar.models import Student, Course
        from attendance.models import AttendanceRecord, StudentAttendance
        
        # Get student
        try:
            student = Student.objects.get(matricule=matricule)
        except Student.DoesNotExist:
            return Response(
                {'error': f'Student with matricule {matricule} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Get course
        try:
            course = Course.objects.get(id=course_id)
        except Course.DoesNotExist:
            return Response(
                {'error': f'Course with ID {course_id} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Check enrollment
        from registrar.models import CourseEnrollment
        is_enrolled = CourseEnrollment.objects.filter(
            course=course,
            student=student,
            is_active=True
        ).exists()
        
        if not is_enrolled:
            return Response(
                {'error': 'You are not enrolled in this course'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Get all attendance records for this course
        attendance_records = AttendanceRecord.objects.filter(
            course=course
        ).order_by('-date')[:30]  # Get last 30 records
        
        # Get student's attendance for these records
        student_attendances = StudentAttendance.objects.filter(
            attendance_record__in=attendance_records,
            student=student
        ).select_related('attendance_record')
        
        # Create mapping of record to attendance
        attendance_map = {sa.attendance_record_id: sa for sa in student_attendances}
        
        # Process attendance records
        attendance_data = []
        total_classes = 0
        present_count = 0
        
        for record in attendance_records:
            student_attendance = attendance_map.get(record.id)
            
            # If attendance was taken but student wasn't marked, count as absent
            if record.total_students > 0:
                total_classes += 1
                
                if student_attendance and student_attendance.is_present:
                    present_count += 1
                    status_str = 'present'
                else:
                    status_str = 'absent'
            else:
                # No attendance taken that day
                status_str = 'no_attendance'
            
            attendance_data.append({
                'record_id': record.id,
                'date': record.date.isoformat(),
                'total_students': record.total_students,
                'present_count': record.present_count,
                'absent_count': record.absent_count,
                'percentage': record.percentage,
                'status': status_str,
                'is_attendance_taken': record.total_students > 0,
            })
        
        # Calculate attendance statistics
        if total_classes > 0:
            attendance_percentage = (present_count / total_classes) * 100
            absent_count = total_classes - present_count
        else:
            attendance_percentage = 0
            absent_count = 0
        
        # Calculate on scale of 10 (as requested)
        # If 1 present out of 5 total = 2 out of 10
        attendance_on_10 = (present_count / total_classes * 10) if total_classes > 0 else 0
        absent_on_10 = (absent_count / total_classes * 10) if total_classes > 0 else 0
        
        return Response({
            'success': True,
            'course': {
                'id': course.id,
                'code': course.code,
                'name': course.name,
            },
            'attendance_summary': {
                'total_classes': total_classes,
                'present_count': present_count,
                'absent_count': absent_count,
                'attendance_percentage': round(attendance_percentage, 1),
                'present_on_10': round(attendance_on_10, 1),
                'absent_on_10': round(absent_on_10, 1),
                'status': _get_attendance_status(attendance_percentage),
            },
            'attendance_records': attendance_data,
            'student': {
                'matricule': student.matricule,
                'name': student.full_name,
            }
        })
        
    except Exception as e:
        print(f'❌ Error getting attendance: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def get_attendance_stats(request, course_id):
    """Get detailed attendance statistics"""
    try:
        matricule = request.GET.get('matricule')
        if not matricule:
            return Response(
                {'error': 'Matricule is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        from registrar.models import Student, Course
        from attendance.models import AttendanceRecord, StudentAttendance
        from django.db.models import Count, Q
        
        # Get student and course
        student = Student.objects.get(matricule=matricule)
        course = Course.objects.get(id=course_id)
        
        # Get all attendance records where attendance was taken
        attendance_records = AttendanceRecord.objects.filter(
            course=course,
            total_students__gt=0
        )
        
        # Get student's attendance
        student_attendances = StudentAttendance.objects.filter(
            attendance_record__in=attendance_records,
            student=student
        )
        
        # Calculate monthly statistics
        from django.utils import timezone
        today = timezone.now().date()
        
        # This month
        month_start = today.replace(day=1)
        month_attendance = attendance_records.filter(date__gte=month_start)
        month_student_attendance = student_attendances.filter(
            attendance_record__date__gte=month_start
        )
        
        month_total = month_attendance.count()
        month_present = month_student_attendance.filter(is_present=True).count()
        
        # Last month
        last_month = (today.replace(day=1) - timedelta(days=1)).replace(day=1)
        last_month_end = today.replace(day=1) - timedelta(days=1)
        
        last_month_attendance = attendance_records.filter(
            date__gte=last_month,
            date__lte=last_month_end
        )
        last_month_student_attendance = student_attendances.filter(
            attendance_record__date__gte=last_month,
            attendance_record__date__lte=last_month_end
        )
        
        last_month_total = last_month_attendance.count()
        last_month_present = last_month_student_attendance.filter(is_present=True).count()
        
        # Overall
        overall_total = attendance_records.count()
        overall_present = student_attendances.filter(is_present=True).count()
        
        # Calculate percentages
        month_percentage = (month_present / month_total * 100) if month_total > 0 else 0
        last_month_percentage = (last_month_present / last_month_total * 100) if last_month_total > 0 else 0
        overall_percentage = (overall_present / overall_total * 100) if overall_total > 0 else 0
        
        # Convert to scale of 10
        month_on_10 = (month_present / month_total * 10) if month_total > 0 else 0
        last_month_on_10 = (last_month_present / last_month_total * 10) if last_month_total > 0 else 0
        overall_on_10 = (overall_present / overall_total * 10) if overall_total > 0 else 0
        
        return Response({
            'success': True,
            'statistics': {
                'current_month': {
                    'total': month_total,
                    'present': month_present,
                    'absent': month_total - month_present,
                    'percentage': round(month_percentage, 1),
                    'on_10': round(month_on_10, 1),
                },
                'last_month': {
                    'total': last_month_total,
                    'present': last_month_present,
                    'absent': last_month_total - last_month_present,
                    'percentage': round(last_month_percentage, 1),
                    'on_10': round(last_month_on_10, 1),
                },
                'overall': {
                    'total': overall_total,
                    'present': overall_present,
                    'absent': overall_total - overall_present,
                    'percentage': round(overall_percentage, 1),
                    'on_10': round(overall_on_10, 1),
                },
            },
            'student': {
                'matricule': student.matricule,
                'name': student.full_name,
            }
        })
        
    except Exception as e:
        print(f'❌ Error getting attendance stats: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


def _get_attendance_status(percentage):
    """Determine attendance status based on percentage"""
    if percentage >= 75:
        return 'Excellent'
    elif percentage >= 60:
        return 'Good'
    elif percentage >= 40:
        return 'Fair'
    else:
        return 'Poor'
    


# studcourse/views.py - ADD THIS VIEW FOR CA MARKS
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from django.db.models import Sum, Count
from exam.models import CA, CAMark, FinalResult
from registrar.models import Student, Course, CourseEnrollment
from django.utils import timezone

@api_view(['GET'])
def get_course_ca_marks(request, course_id):
    """Get CA marks for a specific course for the logged-in student"""
    try:
        # Get matricule from query parameters
        matricule = request.GET.get('matricule')
        
        if not matricule:
            return Response(
                {'error': 'Matricule is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        print(f"📊 Fetching CA marks for course {course_id}, student {matricule}")
        
        # Get student
        try:
            student = Student.objects.get(matricule=matricule)
        except Student.DoesNotExist:
            return Response(
                {'error': f'Student with matricule {matricule} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Get course
        try:
            course = Course.objects.get(id=course_id)
        except Course.DoesNotExist:
            return Response(
                {'error': f'Course with ID {course_id} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Check enrollment
        is_enrolled = CourseEnrollment.objects.filter(
            course=course,
            student=student,
            is_active=True
        ).exists()
        
        if not is_enrolled:
            return Response(
                {'error': 'You are not enrolled in this course'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Get all active CAs for this course
        ca_list = CA.objects.filter(
            course=course,
            is_active=True
        ).order_by('created_at')
        
        # Calculate marks
        components_data = []
        total_obtained = 0
        total_possible = 0
        
        for ca in ca_list:
            # Get student's mark for this CA
            try:
                ca_mark = CAMark.objects.get(ca=ca, student=student)
                marks_obtained = float(ca_mark.marks_obtained)
            except CAMark.DoesNotExist:
                # If no mark recorded yet, show as 0
                marks_obtained = 0.0
            
            total_obtained += marks_obtained
            total_possible += float(ca.total_marks)
            
            # Add to components
            components_data.append({
                'name': ca.title,
                'obtained': marks_obtained,
                'total': float(ca.total_marks),
                'date': ca.created_at.date().isoformat(),
                'percentage': round((marks_obtained / ca.total_marks * 100), 1) if ca.total_marks > 0 else 0,
                'ca_id': ca.id,
            })
        
        # Calculate CA score out of 30
        ca_score_out_of_30 = 0.0
        if total_possible > 0:
            ca_score_out_of_30 = (total_obtained / total_possible) * 30
        
        # Check if final results are published
        current_year = timezone.now().year
        final_result_published = FinalResult.objects.filter(
            course=course,
            student=student,
            year=current_year,
            semester=course.semester,
            is_published=True
        ).exists()
        
        # Calculate overall percentage
        overall_percentage = 0.0
        if total_possible > 0:
            overall_percentage = (total_obtained / total_possible) * 100
        
        # Get statistics
        statistics = {
            'total_components': len(components_data),
            'total_obtained': round(total_obtained, 2),
            'total_possible': round(total_possible, 2),
            'ca_score_out_of_30': round(ca_score_out_of_30, 2),
            'overall_percentage': round(overall_percentage, 2),
            'components_with_marks': sum(1 for c in components_data if c['obtained'] > 0),
        }
        
        # Check if any CA marks are available
        has_marks = any(c['obtained'] > 0 for c in components_data)
        
        return Response({
            'success': True,
            'course': {
                'id': course.id,
                'code': course.code,
                'name': course.name,
                'teacher': {
                    'id': course.teacher.id,
                    'name': course.teacher.full_name,
                    'email': course.teacher.email,
                },
                'semester': course.semester,
                'level': course.level,
            },
            'student': {
                'matricule': student.matricule,
                'full_name': student.full_name,
                'level': student.level,
            },
            'components': components_data,
            'statistics': statistics,
            'has_marks': has_marks,
            'is_published': final_result_published,
            'last_updated': timezone.now().isoformat(),
            'message': 'No CA marks recorded yet' if not has_marks else 'CA marks loaded successfully',
        })
        
    except Exception as e:
        print(f'❌ Error in get_course_ca_marks: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
    


# studcourse/views.py - ADD THESE VIEWS FOR COURSE RESOURCES
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from resources.models import CourseResource, VideoResource
from registrar.models import Student, Course, CourseEnrollment
from django.utils import timezone

@api_view(['GET'])
def get_course_resources(request, course_id):
    """Get all published resources for a specific course"""
    try:
        # Get matricule from query parameters
        matricule = request.GET.get('matricule')
        
        if not matricule:
            return Response(
                {'error': 'Matricule is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        print(f"📚 Fetching resources for course {course_id}, student {matricule}")
        
        # Get student
        try:
            student = Student.objects.get(matricule=matricule)
        except Student.DoesNotExist:
            return Response(
                {'error': f'Student with matricule {matricule} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Get course
        try:
            course = Course.objects.get(id=course_id)
        except Course.DoesNotExist:
            return Response(
                {'error': f'Course with ID {course_id} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Check enrollment
        is_enrolled = CourseEnrollment.objects.filter(
            course=course,
            student=student,
            is_active=True
        ).exists()
        
        if not is_enrolled:
            return Response(
                {'error': 'You are not enrolled in this course'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Get all published resources for this course
        resources = CourseResource.objects.filter(
            course=course,
            is_published=True
        ).select_related('teacher').order_by('-created_at')
        
        # Categorize resources
        documents = []
        videos_and_media = []
        
        for resource in resources:
            resource_data = {
                'id': resource.id,
                'title': resource.title,
                'description': resource.description or '',
                'resource_type': resource.resource_type,
                'file_name': resource.file_name,
                'file_size': resource.file_size_display,
                'url': resource.url,
                'thumbnail_url': resource.thumbnail_url,
                'icon_name': resource.icon_name,
                'created_at': resource.created_at.strftime('%Y-%m-%d'),
                'teacher': {
                    'name': resource.teacher.full_name,
                    'email': resource.teacher.email,
                }
            }
            
            # Categorize
            if resource.resource_type in ['video', 'link'] or resource.url:
                # It's a video or external link
                videos_and_media.append(resource_data)
                
                # Add video details if available
                try:
                    video_details = resource.video_details
                    resource_data['video_details'] = {
                        'platform': video_details.platform,
                        'duration': video_details.duration,
                        'embed_code': video_details.embed_code,
                    }
                except VideoResource.DoesNotExist:
                    resource_data['video_details'] = None
            else:
                # It's a document/file
                documents.append(resource_data)
                
                # Add file download URL
                if resource.file:
                    resource_data['download_url'] = request.build_absolute_uri(resource.file.url)
                else:
                    resource_data['download_url'] = None
        
        return Response({
            'success': True,
            'course': {
                'id': course.id,
                'code': course.code,
                'name': course.name,
            },
            'student': {
                'matricule': student.matricule,
                'full_name': student.full_name,
            },
            'documents': {
                'count': len(documents),
                'items': documents,
            },
            'videos_and_media': {
                'count': len(videos_and_media),
                'items': videos_and_media,
            },
            'total_resources': len(documents) + len(videos_and_media),
            'last_updated': timezone.now().isoformat(),
        })
        
    except Exception as e:
        print(f'❌ Error in get_course_resources: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def download_resource(request, resource_id):
    """Get download URL for a resource"""
    try:
        matricule = request.GET.get('matricule')
        
        if not matricule:
            return Response(
                {'error': 'Matricule is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Get student
        try:
            student = Student.objects.get(matricule=matricule)
        except Student.DoesNotExist:
            return Response(
                {'error': 'Student not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Get resource
        try:
            resource = CourseResource.objects.get(id=resource_id)
        except CourseResource.DoesNotExist:
            return Response(
                {'error': 'Resource not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Check if student is enrolled in the course
        is_enrolled = CourseEnrollment.objects.filter(
            course=resource.course,
            student=student,
            is_active=True
        ).exists()
        
        if not is_enrolled:
            return Response(
                {'error': 'You are not enrolled in this course'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Check if resource is published
        if not resource.is_published:
            return Response(
                {'error': 'This resource is not available'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Return download information
        if resource.file:
            download_url = request.build_absolute_uri(resource.file.url)
            return Response({
                'success': True,
                'resource': {
                    'id': resource.id,
                    'title': resource.title,
                    'file_name': resource.file_name,
                    'file_size': resource.file_size_display,
                    'download_url': download_url,
                    'resource_type': resource.resource_type,
                },
                'message': 'Download ready',
            })
        elif resource.url:
            return Response({
                'success': True,
                'resource': {
                    'id': resource.id,
                    'title': resource.title,
                    'url': resource.url,
                    'resource_type': resource.resource_type,
                },
                'message': 'Resource is a link',
            })
        else:
            return Response({
                'success': False,
                'error': 'Resource has no file or link',
            })
        
    except Exception as e:
        print(f'❌ Error in download_resource: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )