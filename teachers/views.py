from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from django.db.models import Q
from django.utils import timezone

from registrar.models import CourseEnrollment, Teacher, Course
from core.models import Faculty
from dean_api.models import Announcement
from .models import TeacherActivity, TeacherAnnouncement

# ========== SIMPLE GET DATA ENDPOINTS ==========

@api_view(['GET'])
def get_teacher_profile(request, teacher_id):
    """Get teacher by ID - public endpoint"""
    try:
        print(f"🔍 Looking for teacher with ID: {teacher_id}")
        
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        print(f"✅ Teacher found: {teacher.first_name} {teacher.last_name}")
        
        response_data = {
            'id': teacher.id,
            'teacher_id': teacher.teacher_id,
            'first_name': teacher.first_name,
            'last_name': teacher.last_name,
            'full_name': teacher.full_name,
            'title': teacher.title,
            'gender': teacher.gender,
            'email': teacher.email,
            'phone': teacher.phone,
            'faculty': {
                'id': teacher.faculty.id,
                'name': teacher.faculty.name,
                'code': teacher.faculty.code,
            }
        }
        
        return Response(response_data)
        
    except Teacher.DoesNotExist:
        print(f"❌ Teacher {teacher_id} not found")
        return Response(
            {
                'error': f'Teacher with ID "{teacher_id}" not found',
                'available_teachers': list(Teacher.objects.values_list('teacher_id', flat=True)[:10])
            },
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f"❌ Error in get_teacher_profile: {e}")
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_teacher_dashboard(request, teacher_id):
    """Get dashboard data for a teacher - public endpoint"""
    try:
        print(f"📊 Getting dashboard for teacher: {teacher_id}")
        
        # Get teacher
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        faculty = teacher.faculty
        
        print(f"✅ Teacher found: {teacher.full_name}, Faculty: {faculty.name}")
        
        # Get today's date and weekday
        today = timezone.now().date()
        weekday = today.strftime('%A').lower()
        
        # Get teacher's courses
        courses = Course.objects.filter(teacher=teacher).order_by('code')
        
        # Get dean announcements for the faculty
        dean_announcements = Announcement.objects.filter(
            faculty=faculty
        ).order_by('-date_posted')[:5]
        
        # Get teacher's activities
        teacher_activities = TeacherActivity.objects.filter(
            teacher=teacher,
            is_active=True
        ).order_by('day_of_week', 'start_time')[:5]
        
        # Get teacher's announcements count
        teacher_announcements_count = TeacherAnnouncement.objects.filter(
            teacher=teacher
        ).count()
        
        # Get notifications count (dean announcements from today)
        notifications_count = Announcement.objects.filter(
            faculty=faculty,
            date_posted__date=today
        ).count()
        
        # Get today's classes (simple - courses assigned to teacher)
        # In a real app, you'd filter by actual schedule
        todays_classes = courses[:3]  # Just show first 3 courses as today's classes
        
        # Prepare response
        data = {
            'teacher': {
                'id': teacher.id,
                'teacher_id': teacher.teacher_id,
                'first_name': teacher.first_name,
                'last_name': teacher.last_name,
                'full_name': teacher.full_name,
                'title': teacher.title,
                'email': teacher.email,
                'phone': teacher.phone,
            },
            'faculty': {
                'id': faculty.id,
                'name': faculty.name,
                'code': faculty.code,
            },
            'stats': {
                'notifications': notifications_count,
                'announcements': teacher_announcements_count,
                'activities': teacher_activities.count(),
                'courses': courses.count(),
            },
            'today_classes': [
                {
                    'id': course.id,
                    'code': course.code,
                    'name': course.name,
                    'credits': course.credits,
                    'hours': course.hours,
                    'level': course.level,
                }
                for course in todays_classes
            ],
            'dean_announcements': [
                {
                    'id': ann.id,
                    'title': ann.title,
                    'message': ann.message,
                    'time': get_time_ago(ann.date_posted),
                    'author': ann.author.get_full_name() if ann.author else 'Dean',
                }
                for ann in dean_announcements
            ],
            'my_activities': [
                {
                    'id': activity.id,
                    'title': activity.title,
                    'description': activity.description,
                    'activity_type': activity.activity_type,
                    'day_of_week': activity.day_of_week,
                    'start_time': activity.start_time.strftime('%H:%M'),
                    'end_time': activity.end_time.strftime('%H:%M'),
                    'venue': activity.venue,
                    'goal': activity.goal,
                }
                for activity in teacher_activities
            ],
        }
        
        print(f"✅ Dashboard data prepared: {courses.count()} courses, {notifications_count} notifications")
        return Response(data)
        
    except Teacher.DoesNotExist:
        print(f"❌ Teacher {teacher_id} not found")
        return Response(
            {
                'error': f'Teacher with ID "{teacher_id}" not found',
                'available_teachers': list(Teacher.objects.values_list('teacher_id', flat=True)[:10])
            },
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f"❌ Error in get_teacher_dashboard: {e}")
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

def get_time_ago(date):
    """Convert date to time ago string"""
    now = timezone.now()
    diff = now - date
    
    if diff.days > 0:
        return f"{diff.days} day{'s' if diff.days != 1 else ''} ago"
    elif diff.seconds > 3600:
        hours = diff.seconds // 3600
        return f"{hours} hour{'s' if hours != 1 else ''} ago"
    elif diff.seconds > 60:
        minutes = diff.seconds // 60
        return f"{minutes} minute{'s' if minutes != 1 else ''} ago"
    else:
        return "Just now"

@api_view(['GET'])
def get_teacher_courses(request, teacher_id):
    """Get all courses taught by a teacher"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        courses = Course.objects.filter(teacher=teacher).order_by('code')
        
        # Get search query
        search = request.GET.get('search', '')
        if search:
            courses = courses.filter(
                Q(code__icontains=search) |
                Q(name__icontains=search)
            )
        
        # Apply level filter if provided
        level = request.GET.get('level')
        if level in ['100', '200', '300', '400', '500']:
            courses = courses.filter(level=level)
        
        # Prepare response
        courses_data = []
        for course in courses:
            courses_data.append({
                'id': course.id,
                'code': course.code,
                'name': course.name,
                'credits': course.credits,
                'hours': course.hours,
                'level': course.level,
                'department': {
                    'id': course.department.id,
                    'name': course.department.name,
                    'code': course.department.code,
                },
                'faculty': {
                    'id': course.faculty.id,
                    'name': course.faculty.name,
                    'code': course.faculty.code,
                },
            })
        
        response_data = {
            'teacher': {
                'id': teacher.id,
                'teacher_id': teacher.teacher_id,
                'full_name': teacher.full_name,
            },
            'courses': courses_data,
            'total_courses': courses.count(),
            'search_applied': search if search else None,
            'level_filter': level if level else None,
        }
        
        return Response(response_data)
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading courses: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_teacher_activities(request, teacher_id):
    """Get all activities created by a teacher"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        activities = TeacherActivity.objects.filter(
            teacher=teacher
        ).order_by('day_of_week', 'start_time')
        
        # Filter by activity type if provided
        activity_type = request.GET.get('type')
        if activity_type in ['sports', 'club', 'event']:
            activities = activities.filter(activity_type=activity_type)
        
        # Filter by day if provided
        day = request.GET.get('day')
        if day in ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday']:
            activities = activities.filter(day_of_week=day)
        
        # Search if provided
        search = request.GET.get('search', '')
        if search:
            activities = activities.filter(
                Q(title__icontains=search) |
                Q(description__icontains=search) |
                Q(venue__icontains=search)
            )
        
        # Prepare response
        activities_data = []
        for activity in activities:
            activities_data.append({
                'id': activity.id,
                'title': activity.title,
                'description': activity.description,
                'activity_type': activity.activity_type,
                'day_of_week': activity.day_of_week,
                'start_time': activity.start_time.strftime('%H:%M') if activity.start_time else '',
                'end_time': activity.end_time.strftime('%H:%M') if activity.end_time else '',
                'venue': activity.venue,
                'goal': activity.goal,
                'is_active': activity.is_active,
                'created_at': activity.created_at.isoformat() if activity.created_at else '',
            })
        
        response_data = {
            'teacher': {
                'id': teacher.id,
                'teacher_id': teacher.teacher_id,
                'full_name': teacher.full_name,
            },
            'activities': activities_data,
            'total_activities': activities.count(),
            'filters_applied': {
                'type': activity_type if activity_type else None,
                'day': day if day else None,
                'search': search if search else None,
            }
        }
        
        return Response(response_data)
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading activities: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_teacher_announcements(request, teacher_id):
    """Get announcements made by a teacher"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        announcements = TeacherAnnouncement.objects.filter(
            teacher=teacher
        ).order_by('-created_at')
        
        # Search if provided
        search = request.GET.get('search', '')
        if search:
            announcements = announcements.filter(
                Q(title__icontains=search) |
                Q(message__icontains=search)
            )
        
        # Filter by urgency if provided
        urgent = request.GET.get('urgent')
        if urgent == 'true':
            announcements = announcements.filter(is_urgent=True)
        
        # Prepare response
        announcements_data = []
        for announcement in announcements:
            announcements_data.append({
                'id': announcement.id,
                'title': announcement.title,
                'message': announcement.message,
                'is_urgent': announcement.is_urgent,
                'created_at': announcement.created_at,
                'faculty': {
                    'id': announcement.faculty.id,
                    'name': announcement.faculty.name,
                    'code': announcement.faculty.code,
                },
            })
        
        response_data = {
            'teacher': {
                'id': teacher.id,
                'teacher_id': teacher.teacher_id,
                'full_name': teacher.full_name,
            },
            'announcements': announcements_data,
            'total_announcements': announcements.count(),
            'search_applied': search if search else None,
        }
        
        return Response(response_data)
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading announcements: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

# ========== CREATE/UPDATE ENDPOINTS ==========

@api_view(['POST'])
def create_teacher_activity_api(request, teacher_id):
    """API endpoint to create teacher activity"""
    try:
        print(f"🎯 Creating activity for teacher: {teacher_id}")
        
        # Get teacher
        try:
            teacher = Teacher.objects.get(teacher_id=teacher_id)
        except Teacher.DoesNotExist:
            return Response(
                {'error': f'Teacher with ID {teacher_id} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        faculty = teacher.faculty
        
        # Get data from request
        data = request.data
        
        # Validate required fields
        required_fields = ['title', 'description', 'activity_type', 'day_of_week', 
                          'start_time', 'end_time', 'venue']
        for field in required_fields:
            if field not in data:
                return Response(
                    {'error': f'{field.replace("_", " ").title()} is required'},
                    status=status.HTTP_400_BAD_REQUEST
                )
        
        # Validate activity type
        if data['activity_type'] not in ['sports', 'club', 'event']:
            return Response(
                {'error': 'Activity type must be one of: sports, club, event'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Validate day of week
        valid_days = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday']
        if data['day_of_week'].lower() not in valid_days:
            return Response(
                {'error': f'Day must be one of: {", ".join(valid_days)}'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Parse time strings to time objects
        try:
            # Try different time formats
            from datetime import datetime
            
            # Try HH:MM format first
            start_time_str = data['start_time']
            end_time_str = data['end_time']
            
            # Remove any AM/PM and whitespace
            start_time_str = start_time_str.strip().upper().replace('AM', '').replace('PM', '').strip()
            end_time_str = end_time_str.strip().upper().replace('AM', '').replace('PM', '').strip()
            
            # Parse time
            start_time_obj = datetime.strptime(start_time_str, '%H:%M').time()
            end_time_obj = datetime.strptime(end_time_str, '%H:%M').time()
            
        except ValueError as e:
            print(f"❌ Error parsing time: {e}")
            return Response(
                {'error': f'Invalid time format. Use HH:MM format (e.g., 14:00 for 2:00 PM)'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Create activity
        try:
            activity = TeacherActivity.objects.create(
                title=data['title'],
                description=data['description'],
                activity_type=data['activity_type'],
                day_of_week=data['day_of_week'].lower(),
                start_time=start_time_obj,  # Use the parsed time object
                end_time=end_time_obj,      # Use the parsed time object
                venue=data['venue'],
                goal=data.get('goal', ''),
                teacher=teacher,
                faculty=faculty,
                is_active=True
            )
            
            print(f"✅ Activity created in database: {activity.title}")
            
            # Return success response
            return Response({
                'success': True,
                'message': 'Activity created successfully',
                'activity': {
                    'id': activity.id,
                    'title': activity.title,
                    'description': activity.description,
                    'activity_type': activity.activity_type,
                    'day_of_week': activity.day_of_week,
                    'start_time': activity.start_time.strftime('%H:%M'),
                    'end_time': activity.end_time.strftime('%H:%M'),
                    'venue': activity.venue,
                    'goal': activity.goal,
                    'teacher': teacher.full_name,
                    'faculty': faculty.name,
                    'created_at': activity.created_at,
                }
            }, status=status.HTTP_201_CREATED)
            
        except Exception as e:
            print(f'❌ Database error creating activity: {e}')
            return Response(
                {'error': f'Database error: {str(e)}'},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
        
    except Exception as e:
        print(f'❌ Error creating activity: {e}')
        return Response(
            {'error': f'Failed to create activity: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['DELETE', 'POST'])  # Allow both DELETE and POST methods
def delete_teacher_activity(request, teacher_id, activity_id):
    """Delete a teacher activity"""
    try:
        print(f"🗑️ Deleting activity {activity_id} for teacher {teacher_id}")
        
        # Get teacher
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Get activity
        activity = TeacherActivity.objects.get(id=activity_id, teacher=teacher)
        
        # Store activity title for response
        activity_title = activity.title
        
        # Delete activity
        activity.delete()
        
        print(f"✅ Activity deleted: {activity_title}")
        
        return Response({
            'success': True,
            'message': f'Activity "{activity_title}" deleted successfully',
        })
        
    except Teacher.DoesNotExist:
        print(f"❌ Teacher {teacher_id} not found")
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except TeacherActivity.DoesNotExist:
        print(f"❌ Activity {activity_id} not found for teacher {teacher_id}")
        return Response(
            {'error': f'Activity with ID {activity_id} not found for this teacher'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error deleting activity: {e}')
        return Response(
            {'error': f'Failed to delete activity: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

# ========= LIST/DEBUG ENDPOINTS ==========

@api_view(['GET'])
def list_all_teachers(request):
    """List all teachers for debugging"""
    teachers = Teacher.objects.all().values('teacher_id', 'first_name', 'last_name', 'email', 'faculty__name')[:50]
    
    return Response({
        'total_teachers': teachers.count(),
        'teachers': list(teachers),
        'message': 'First 50 teachers from registrar.models.Teacher'
    })

@api_view(['GET'])
def get_teacher_notifications(request, teacher_id):
    """Get notifications for teacher (dean announcements from today)"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        faculty = teacher.faculty
        
        today = timezone.now().date()
        notifications = Announcement.objects.filter(
            faculty=faculty,
            date_posted__date=today
        ).order_by('-date_posted')
        
        # Count total notifications
        total = notifications.count()
        
        # Prepare response
        notifications_data = []
        for notification in notifications:
            notifications_data.append({
                'id': notification.id,
                'title': notification.title,
                'message': notification.message,
                'time': get_time_ago(notification.date_posted),
                'author': notification.author.get_full_name() if notification.author else 'Dean',
                'is_read': False,  # You can add read status in your model
            })
        
        response_data = {
            'teacher': {
                'id': teacher.id,
                'teacher_id': teacher.teacher_id,
                'full_name': teacher.full_name,
            },
            'notifications': notifications_data,
            'total': total,
            'unread_count': total,  # All notifications are unread for now
        }
        
        return Response(response_data)
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading notifications: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_teacher_full_announcements(request, teacher_id):
    """Get all announcements made by teacher"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        announcements = TeacherAnnouncement.objects.filter(
            teacher=teacher
        ).order_by('-created_at')
        
        announcements_data = []
        for announcement in announcements:
            announcements_data.append({
                'id': announcement.id,
                'title': announcement.title,
                'message': announcement.message,
                'is_urgent': announcement.is_urgent,
                'created_at': announcement.created_at.isoformat(),
                'time_ago': get_time_ago(announcement.created_at),
                'faculty': announcement.faculty.name,
            })
        
        response_data = {
            'teacher': {
                'id': teacher.id,
                'teacher_id': teacher.teacher_id,
                'full_name': teacher.full_name,
            },
            'announcements': announcements_data,
            'total': announcements.count(),
        }
        
        return Response(response_data)
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading teacher announcements: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_teacher_all_activities(request, teacher_id):
    """Get all activities for teacher"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        activities = TeacherActivity.objects.filter(
            teacher=teacher,
            is_active=True
        ).order_by('day_of_week', 'start_time')
        
        # Group by activity type
        sports = activities.filter(activity_type='sports')
        clubs = activities.filter(activity_type='club')
        events = activities.filter(activity_type='event')
        
        activities_data = []
        for activity in activities:
            activities_data.append({
                'id': activity.id,
                'title': activity.title,
                'description': activity.description,
                'activity_type': activity.activity_type,
                'day_of_week': activity.day_of_week,
                'start_time': activity.start_time.strftime('%H:%M'),
                'end_time': activity.end_time.strftime('%H:%M'),
                'venue': activity.venue,
                'goal': activity.goal,
                'created_at': activity.created_at.isoformat(),
            })
        
        response_data = {
            'teacher': {
                'id': teacher.id,
                'teacher_id': teacher.teacher_id,
                'full_name': teacher.full_name,
            },
            'activities': activities_data,
            'counts': {
                'total': activities.count(),
                'sports': sports.count(),
                'clubs': clubs.count(),
                'events': events.count(),
            },
            'by_type': {
                'sports': [
                    {
                        'id': activity.id,
                        'title': activity.title,
                        'time': f"{activity.day_of_week} {activity.start_time.strftime('%H:%M')}",
                        'venue': activity.venue,
                    }
                    for activity in sports
                ],
                'clubs': [
                    {
                        'id': activity.id,
                        'title': activity.title,
                        'time': f"{activity.day_of_week} {activity.start_time.strftime('%H:%M')}",
                        'venue': activity.venue,
                    }
                    for activity in clubs
                ],
                'events': [
                    {
                        'id': activity.id,
                        'title': activity.title,
                        'time': f"{activity.day_of_week} {activity.start_time.strftime('%H:%M')}",
                        'venue': activity.venue,
                    }
                    for activity in events
                ],
            }
        }
        
        return Response(response_data)
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading activities: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_teacher_all_courses(request, teacher_id):
    """Get all courses for teacher with detailed info"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        courses = Course.objects.filter(teacher=teacher).order_by('code')
        
        # Group by level
        level_100 = courses.filter(level='100')
        level_200 = courses.filter(level='200')
        level_300 = courses.filter(level='300')
        level_400 = courses.filter(level='400')
        level_500 = courses.filter(level='500')
        
        courses_data = []
        for course in courses:
            courses_data.append({
                'id': course.id,
                'code': course.code,
                'name': course.name,
                'credits': course.credits,
                'hours': course.hours,
                'level': course.level,
                'department': course.department.name,
                'students_count': 0,  # You can add this if you have student enrollment
                'assignments_count': 0,  # You can add this if you have assignments
            })
        
        response_data = {
            'teacher': {
                'id': teacher.id,
                'teacher_id': teacher.teacher_id,
                'full_name': teacher.full_name,
            },
            'courses': courses_data,
            'counts': {
                'total': courses.count(),
                'level_100': level_100.count(),
                'level_200': level_200.count(),
                'level_300': level_300.count(),
                'level_400': level_400.count(),
                'level_500': level_500.count(),
            },
            'by_level': {
                '100': [
                    {
                        'id': course.id,
                        'code': course.code,
                        'name': course.name,
                        'credits': course.credits,
                    }
                    for course in level_100
                ],
                '200': [
                    {
                        'id': course.id,
                        'code': course.code,
                        'name': course.name,
                        'credits': course.credits,
                    }
                    for course in level_200
                ],
                '300': [
                    {
                        'id': course.id,
                        'code': course.code,
                        'name': course.name,
                        'credits': course.credits,
                    }
                    for course in level_300
                ],
                '400': [
                    {
                        'id': course.id,
                        'code': course.code,
                        'name': course.name,
                        'credits': course.credits,
                    }
                    for course in level_400
                ],
                '500': [
                    {
                        'id': course.id,
                        'code': course.code,
                        'name': course.name,
                        'credits': course.credits,
                    }
                    for course in level_500
                ],
            }
        }
        
        return Response(response_data)
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading courses: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
    

# Add these to teachers/views.py

@api_view(['GET'])
# In teachers/views.py, update get_teacher_courses_list
def get_teacher_courses_list(request, teacher_id):
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        courses = Course.objects.filter(teacher=teacher).select_related('department', 'faculty')
        
        courses_data = []
        for course in courses:
            # Count active enrollments
            student_count = CourseEnrollment.objects.filter(
                course=course, 
                is_active=True
            ).count() if hasattr(course, 'enrollments') else 0
            
            courses_data.append({
                'id': course.id,
                'code': course.code,
                'name': course.name,
                'title': course.name,
                'department': course.department.name,
                'faculty': course.faculty.name,
                'credits': course.credits,
                'hours': course.hours,
                'level': course.level,
                'semester': course.semester if hasattr(course, 'semester') else 1,
                'student_count': student_count,
                'teacher': {
                    'id': course.teacher.id,
                    'teacher_id': course.teacher.teacher_id,
                    'full_name': course.teacher.full_name,
                }
            })
        
        # ... rest of the function
        
        response_data = {
            'success': True,
            'teacher': {
                'id': teacher.id,
                'teacher_id': teacher.teacher_id,
                'full_name': teacher.full_name,
            },
            'courses': courses_data,
            'total_courses': courses.count(),
        }
        
        return Response(response_data)
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading courses list: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_course_details(request, course_id):
    """Get detailed information about a specific course"""
    try:
        course = Course.objects.select_related('teacher', 'department', 'faculty').get(id=course_id)
        
        # Get student count (you need to implement this based on your enrollment model)
        student_count = 0  # Placeholder
        
        course_data = {
            'id': course.id,
            'code': course.code,
            'name': course.name,
            'title': course.name,  # For compatibility
            'description': f"{course.code}: {course.name} - {course.credits} credits",
            'department': course.department.name,
            'faculty': course.faculty.name,
            'credits': course.credits,
            'hours': course.hours,
            'level': course.level,
            'semester': course.semester if hasattr(course, 'semester') else 1,
            'student_count': student_count,
            'teacher': {
                'id': course.teacher.id,
                'teacher_id': course.teacher.teacher_id,
                'full_name': course.teacher.full_name,
                'title': course.teacher.title,
                'email': course.teacher.email,
            }
        }
        
        return Response({
            'success': True,
            'course': course_data
        })
        
    except Course.DoesNotExist:
        return Response(
            {'error': f'Course with ID {course_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading course details: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )