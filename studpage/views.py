# studpage/views.py
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from django.utils import timezone
from django.db.models import Q
import datetime

from .models import ReportAttachment, StudentReport
from .serializers import StudentReportSerializer, DashboardDataSerializer
from registrar.models import Student, Course, CourseEnrollment
from profiles.models import StudentProfile
from dean_api.models import Announcement, Timetable
from events.models import Event

@api_view(['GET'])
def get_dashboard_data(request):
    """Get all data for student dashboard"""
    try:
        student_id = request.GET.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Get student and profile
        student = Student.objects.get(matricule=student_id)
        student_profile, _ = StudentProfile.objects.get_or_create(student=student)
        
        # 1. Get nickname from profile
        nickname = student_profile.nickname or student.first_name
        
        # 2. Get today's courses from timetable
        today = datetime.datetime.now().strftime('%A')
        today_courses = []
        
        # Get student's timetable entries for today
        try:
            timetable_entries = Timetable.objects.filter(
                faculty=student.faculty,
                day=today
            ).prefetch_related('courses')
            
            for entry in timetable_entries:
                # Check if student is enrolled in any of these courses
                enrolled_courses = CourseEnrollment.objects.filter(
                    student=student,
                    course__in=entry.courses.all(),
                    is_active=True
                ).select_related('course', 'course__teacher')
                
                for enrollment in enrolled_courses:
                    today_courses.append(enrollment.course)
        except Exception as e:
            print(f"Note: Error loading timetable: {e}")
            today_courses = []
        
        # 3. Get announcements from dean API for student's faculty
        announcements = []
        try:
            faculty_announcements = Announcement.objects.filter(
                faculty=student.faculty
            ).select_related('author').order_by('-date_posted')[:5]
            
            for ann in faculty_announcements:
                announcements.append({
                    'id': ann.id,
                    'title': ann.title,
                    'message': ann.message[:200] + '...' if len(ann.message) > 200 else ann.message,
                    'author': ann.author.get_full_name(),
                    'date_posted': ann.date_posted.strftime('%b %d, %Y %I:%M %p'),
                })
        except Exception as e:
            print(f"Note: Error loading announcements: {e}")
            announcements = []
        
        # 4. Get upcoming events
        upcoming_events = []
        try:
            now = timezone.now()
            next_week = now + timezone.timedelta(days=7)
            
            events = Event.objects.filter(
                is_published=True,
                faculty=student.faculty,
                start_date__gte=now,
                start_date__lte=next_week
            ).prefetch_related('images').order_by('start_date')[:3]
            
            for event in events:
                primary_image = event.images.filter(is_primary=True).first()
                image_url = None
                if primary_image and primary_image.image:
                    image_url = request.build_absolute_uri(primary_image.image.url)
                
                upcoming_events.append({
                    'id': event.id,
                    'title': event.title,
                    'date': event.start_date.strftime('%b %d • %I:%M %p'),
                    'location': event.location,
                    'image_url': image_url,
                    'type': event.get_event_type_display(),
                })
        except Exception as e:
            print(f"Note: Error loading events: {e}")
            upcoming_events = []
        
        # 5. Check for pending reports
        has_pending_reports = StudentReport.objects.filter(
            student=student,
            status__in=['pending', 'in_progress']
        ).exists()
        
        # Prepare response data
        dashboard_data = {
            'nickname': nickname,
            'today_courses': today_courses,
            'announcements': announcements,
            'upcoming_events': upcoming_events,
            'has_pending_reports': has_pending_reports,
        }
        
        serializer = DashboardDataSerializer(dashboard_data)
        
        return Response({
            'success': True,
            'dashboard': serializer.data,
            'student': {
                'id': student.id,
                'matricule': student.matricule,
                'full_name': student.full_name,
                'faculty': student.faculty.name,
                'level': student.level,
            }
        })
        
    except Student.DoesNotExist:
        return Response(
            {'error': 'Student not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading dashboard data: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
def create_report(request):
    """Create a new report"""
    try:
        student_id = request.data.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        student = Student.objects.get(matricule=student_id)
        
        data = request.data
        
        # Create report
        report = StudentReport.objects.create(
            student=student,
            report_type=data.get('report_type', 'other'),
            title=data.get('title', 'Untitled Report'),
            description=data.get('description', ''),
            course_id=data.get('course_id'),
            teacher_id=data.get('teacher_id'),
            facility=data.get('facility', ''),
            priority=data.get('priority', 3),
        )
        
        # Handle file attachments
        files = request.FILES.getlist('attachments')
        for file in files:
            ReportAttachment.objects.create(
                report=report,
                file=file,
                file_name=file.name
            )
        
        serializer = StudentReportSerializer(report, context={'request': request})
        
        return Response({
            'success': True,
            'message': 'Report submitted successfully',
            'report': serializer.data
        }, status=status.HTTP_201_CREATED)
        
    except Student.DoesNotExist:
        return Response(
            {'error': 'Student not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error creating report: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def get_student_reports(request):
    """Get all reports for a student"""
    try:
        student_id = request.GET.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        student = Student.objects.get(matricule=student_id)
        
        reports = StudentReport.objects.filter(
            student=student
        ).select_related('course', 'teacher').prefetch_related('attachments').order_by('-created_at')
        
        # Filter by status if provided
        status_filter = request.GET.get('status')
        if status_filter:
            reports = reports.filter(status=status_filter)
        
        serializer = StudentReportSerializer(reports, many=True, context={'request': request})
        
        return Response({
            'success': True,
            'reports': serializer.data,
            'count': reports.count(),
            'status_counts': {
                'pending': reports.filter(status='pending').count(),
                'in_progress': reports.filter(status='in_progress').count(),
                'resolved': reports.filter(status='resolved').count(),
                'closed': reports.filter(status='closed').count(),
            }
        })
        
    except Student.DoesNotExist:
        return Response(
            {'error': 'Student not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading reports: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def get_timetable(request):
    """Get complete timetable for student"""
    try:
        student_id = request.GET.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        student = Student.objects.get(matricule=student_id)
        
        # Get all timetable entries for student's faculty
        timetable_entries = Timetable.objects.filter(
            faculty=student.faculty
        ).prefetch_related('courses').order_by('day', 'time_slot')
        
        # Organize by day
        timetable_by_day = {}
        DAYS = ['Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday']
        
        for day in DAYS:
            timetable_by_day[day] = []
        
        for entry in timetable_entries:
            # Get courses that student is enrolled in
            student_courses = []
            for course in entry.courses.all():
                is_enrolled = CourseEnrollment.objects.filter(
                    student=student,
                    course=course,
                    is_active=True
                ).exists()
                
                if is_enrolled:
                    student_courses.append({
                        'id': course.id,
                        'code': course.code,
                        'name': course.name,
                        'teacher': course.teacher.full_name,
                    })
            
            if student_courses:
                timetable_by_day[entry.day].append({
                    'time_slot': entry.time_slot,
                    'hall': entry.hall,
                    'courses': student_courses,
                })
        
        return Response({
            'success': True,
            'faculty': student.faculty.name,
            'student_level': student.level,
            'timetable': timetable_by_day,
        })
        
    except Student.DoesNotExist:
        return Response(
            {'error': 'Student not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading timetable: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def get_courses_for_report(request):
    """Get courses for report dropdown"""
    try:
        student_id = request.GET.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        student = Student.objects.get(matricule=student_id)
        
        # Get active course enrollments
        enrollments = CourseEnrollment.objects.filter(
            student=student,
            is_active=True
        ).select_related('course', 'course__teacher')
        
        courses = []
        for enrollment in enrollments:
            courses.append({
                'id': enrollment.course.id,
                'code': enrollment.course.code,
                'name': enrollment.course.name,
                'teacher': {
                    'id': enrollment.course.teacher.id,
                    'name': enrollment.course.teacher.full_name,
                }
            })
        
        return Response({
            'success': True,
            'courses': courses,
        })
        
    except Student.DoesNotExist:
        return Response(
            {'error': 'Student not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading courses: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
    
# studpage/views.py - ADD THESE VIEWS
from django.utils import timezone
from notifications.models import StudentNotification
from assignments.models import Assignment, AssignmentSubmission

@api_view(['GET'])
def get_student_notifications(request):
    """Get all notifications for a student"""
    try:
        student_id = request.GET.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        student = Student.objects.get(matricule=student_id)
        
        # Get notifications
        notifications = StudentNotification.objects.filter(
            student=student
        ).select_related('assignment', 'assignment__course').order_by('-created_at')
        
        # Filter by type if provided
        notification_type = request.GET.get('type')
        if notification_type:
            notifications = notifications.filter(notification_type=notification_type)
        
        # Filter unread only if requested
        unread_only = request.GET.get('unread_only', 'false').lower() == 'true'
        if unread_only:
            notifications = notifications.filter(is_read=False)
        
        # Prepare response data
        notifications_data = []
        for notification in notifications:
            # Skip expired notifications
            if notification.is_expired:
                continue
                
            notification_data = {
                'id': notification.id,
                'type': notification.notification_type,
                'type_display': notification.get_notification_type_display(),
                'priority': notification.priority,
                'title': notification.title,
                'message': notification.message,
                'data': notification.data,
                'is_read': notification.is_read,
                'is_actionable': notification.is_actionable,
                'action_taken': notification.action_taken,
                'action_text': notification.action_text,
                'action_url': notification.action_url,
                'created_at': notification.created_at.strftime('%Y-%m-%d %H:%M:%S'),
                'created_at_relative': _get_relative_time(notification.created_at),
                'is_expired': notification.is_expired,
            }
            
            # Add assignment info if available
            if notification.assignment:
                notification_data['assignment'] = {
                    'id': notification.assignment.id,
                    'title': notification.assignment.title,
                    'course': {
                        'id': notification.assignment.course.id,
                        'code': notification.assignment.course.code,
                        'name': notification.assignment.course.name,
                    },
                    'due_date': notification.assignment.due_date.strftime('%Y-%m-%d %H:%M:%S') if notification.assignment.due_date else None,
                    'days_left': notification.assignment.days_left,
                    'total_points': notification.assignment.total_points,
                }
            
            notifications_data.append(notification_data)
        
        # Get counts
        unread_count = StudentNotification.objects.filter(
            student=student,
            is_read=False
        ).exclude(
            created_at__lt=timezone.now() - timezone.timedelta(days=30)  # Exclude very old notifications
        ).count()
        
        assignment_notifications = StudentNotification.objects.filter(
            student=student,
            notification_type__in=['assignment_new', 'assignment_due'],
            is_read=False,
            action_taken=False
        ).count()
        
        return Response({
            'success': True,
            'notifications': notifications_data,
            'counts': {
                'total': len(notifications_data),
                'unread': unread_count,
                'assignment_notifications': assignment_notifications,
                'by_type': {
                    'assignment': StudentNotification.objects.filter(
                        student=student,
                        notification_type__in=['assignment_new', 'assignment_due', 'assignment_graded']
                    ).count(),
                    'announcement': StudentNotification.objects.filter(
                        student=student,
                        notification_type='announcement'
                    ).count(),
                    'event': StudentNotification.objects.filter(
                        student=student,
                        notification_type='event'
                    ).count(),
                    'system': StudentNotification.objects.filter(
                        student=student,
                        notification_type='system'
                    ).count(),
                }
            }
        })
        
    except Student.DoesNotExist:
        return Response(
            {'error': 'Student not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading notifications: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
def mark_notification_read(request, notification_id):
    """Mark a notification as read"""
    try:
        student_id = request.data.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        notification = StudentNotification.objects.get(
            id=notification_id,
            student__matricule=student_id
        )
        
        notification.mark_as_read()
        
        return Response({
            'success': True,
            'message': 'Notification marked as read',
        })
        
    except StudentNotification.DoesNotExist:
        return Response(
            {'error': 'Notification not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error marking notification as read: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
def mark_all_notifications_read(request):
    """Mark all notifications as read for a student"""
    try:
        student_id = request.data.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        student = Student.objects.get(matricule=student_id)
        
        updated_count = StudentNotification.objects.filter(
            student=student,
            is_read=False
        ).update(is_read=True)
        
        return Response({
            'success': True,
            'message': f'Marked {updated_count} notifications as read',
            'updated_count': updated_count,
        })
        
    except Student.DoesNotExist:
        return Response(
            {'error': 'Student not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error marking all notifications as read: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
def mark_assignment_completed(request, assignment_id):
    """Mark an assignment notification as completed/action taken"""
    try:
        student_id = request.data.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        student = Student.objects.get(matricule=student_id)
        assignment = Assignment.objects.get(id=assignment_id)
        
        # Get all notifications for this assignment
        notifications = StudentNotification.objects.filter(
            student=student,
            assignment=assignment,
            notification_type__in=['assignment_new', 'assignment_due'],
            action_taken=False
        )
        
        # Mark notifications as action taken
        updated_count = 0
        for notification in notifications:
            notification.mark_action_taken()
            updated_count += 1
        
        # Also check if assignment is submitted
        try:
            submission = AssignmentSubmission.objects.get(
                assignment=assignment,
                student=student
            )
            has_submission = submission.is_submitted
        except AssignmentSubmission.DoesNotExist:
            has_submission = False
        
        return Response({
            'success': True,
            'message': f'Marked {updated_count} notifications as completed',
            'updated_count': updated_count,
            'has_submission': has_submission,
        })
        
    except Student.DoesNotExist:
        return Response(
            {'error': 'Student not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Assignment.DoesNotExist:
        return Response(
            {'error': 'Assignment not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error marking assignment as completed: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def get_assignment_notifications(request):
    """Get assignment-specific notifications for a student"""
    try:
        student_id = request.GET.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        student = Student.objects.get(matricule=student_id)
        
        # Get assignment notifications
        notifications = StudentNotification.objects.filter(
            student=student,
            notification_type__in=['assignment_new', 'assignment_due', 'assignment_graded'],
            is_read=False,
            action_taken=False
        ).select_related(
            'assignment',
            'assignment__course',
            'assignment__teacher'
        ).order_by('-priority', '-created_at')
        
        # Prepare response data
        notifications_data = []
        for notification in notifications:
            if notification.assignment:
                notifications_data.append({
                    'id': notification.id,
                    'notification_id': notification.id,
                    'assignment_id': notification.assignment.id,
                    'title': notification.assignment.title,
                    'course_code': notification.assignment.course.code,
                    'course_name': notification.assignment.course.name,
                    'teacher_name': notification.assignment.teacher.full_name,
                    'due_date': notification.assignment.due_date.strftime('%Y-%m-%d %H:%M:%S') if notification.assignment.due_date else None,
                    'days_left': notification.assignment.days_left,
                    'total_points': notification.assignment.total_points,
                    'notification_type': notification.notification_type,
                    'notification_message': notification.message,
                    'priority': notification.priority,
                    'created_at': notification.created_at.strftime('%Y-%m-%d %H:%M:%S'),
                    'is_overdue': notification.assignment.is_overdue,
                })
        
        return Response({
            'success': True,
            'assignments': notifications_data,
            'count': len(notifications_data),
        })
        
    except Student.DoesNotExist:
        return Response(
            {'error': 'Student not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading assignment notifications: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['DELETE'])
def delete_notification(request, notification_id):
    """Delete a notification"""
    try:
        student_id = request.data.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        notification = StudentNotification.objects.get(
            id=notification_id,
            student__matricule=student_id
        )
        
        notification_title = notification.title
        notification.delete()
        
        return Response({
            'success': True,
            'message': f'Notification "{notification_title}" deleted',
        })
        
    except StudentNotification.DoesNotExist:
        return Response(
            {'error': 'Notification not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error deleting notification: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


def _get_relative_time(dt):
    """Helper function to get relative time string"""
    from django.utils import timezone
    from django.utils.timesince import timesince
    
    now = timezone.now()
    if dt > now:
        return 'in the future'
    
    diff = now - dt
    
    if diff.days > 365:
        years = diff.days // 365
        return f'{years} year{"s" if years > 1 else ""} ago'
    elif diff.days > 30:
        months = diff.days // 30
        return f'{months} month{"s" if months > 1 else ""} ago'
    elif diff.days > 0:
        return f'{diff.days} day{"s" if diff.days > 1 else ""} ago'
    elif diff.seconds > 3600:
        hours = diff.seconds // 3600
        return f'{hours} hour{"s" if hours > 1 else ""} ago'
    elif diff.seconds > 60:
        minutes = diff.seconds // 60
        return f'{minutes} minute{"s" if minutes > 1 else ""} ago'
    else:
        return 'just now'