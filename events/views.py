# events/views.py
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from django.utils import timezone
from django.db.models import Q

from .models import Event, EventRegistration
from .serializers import EventSerializer
from registrar.models import Student
from core.models import Faculty

@api_view(['GET'])
def get_events(request):
    """Get events for the current student's faculty"""
    try:
        # Get student from authenticated user
        student_id = request.GET.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        student = Student.objects.get(matricule=student_id)
        faculty = student.faculty
        
        # Get query parameters
        event_type = request.GET.get('type')
        upcoming_only = request.GET.get('upcoming', 'false').lower() == 'true'
        
        # Build query
        events = Event.objects.filter(
            is_published=True,
            faculty=faculty
        ).prefetch_related('images')
        
        # Filter by type if provided
        if event_type:
            events = events.filter(event_type=event_type)
        
        # Filter upcoming events only
        if upcoming_only:
            events = events.filter(start_date__gte=timezone.now())
        
        # Order by start date
        events = events.order_by('start_date')
        
        serializer = EventSerializer(events, many=True, context={'request': request})
        
        return Response({
            'success': True,
            'faculty': faculty.name,
            'events': serializer.data,
            'count': events.count(),
        })
        
    except Student.DoesNotExist:
        return Response(
            {'error': 'Student not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading events: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def get_event_detail(request, event_id):
    """Get detailed information about a specific event"""
    try:
        event = Event.objects.get(id=event_id, is_published=True)
        
        serializer = EventSerializer(event, context={'request': request})
        
        return Response({
            'success': True,
            'event': serializer.data
        })
        
    except Event.DoesNotExist:
        return Response(
            {'error': 'Event not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading event details: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
def register_for_event(request, event_id):
    """Register a student for an event"""
    try:
        student_id = request.data.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        event = Event.objects.get(id=event_id, is_published=True)
        student = Student.objects.get(matricule=student_id)
        
        # Check if student is already registered
        existing_registration = EventRegistration.objects.filter(
            event=event,
            student=student
        ).exists()
        
        if existing_registration:
            return Response(
                {'error': 'Already registered for this event'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Check if event is full
        if event.max_participants:
            current_registrations = event.registrations.count()
            if current_registrations >= event.max_participants:
                return Response(
                    {'error': 'Event is full'},
                    status=status.HTTP_400_BAD_REQUEST
                )
        
        # Create registration
        registration = EventRegistration.objects.create(
            event=event,
            student=student
        )
        
        return Response({
            'success': True,
            'message': f'Successfully registered for {event.title}',
            'registration_id': registration.id
        })
        
    except Event.DoesNotExist:
        return Response(
            {'error': 'Event not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Student.DoesNotExist:
        return Response(
            {'error': 'Student not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error registering for event: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def get_upcoming_events(request):
    """Get upcoming events (next 7 days) for dashboard carousel"""
    try:
        student_id = request.GET.get('student_id')
        if not student_id:
            return Response(
                {'error': 'Student ID is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        student = Student.objects.get(matricule=student_id)
        faculty = student.faculty
        
        now = timezone.now()
        next_week = now + timezone.timedelta(days=7)
        
        events = Event.objects.filter(
            is_published=True,
            faculty=faculty,
            start_date__gte=now,
            start_date__lte=next_week
        ).prefetch_related('images').order_by('start_date')[:5]  # Limit to 5 for carousel
        
        serializer = EventSerializer(events, many=True, context={'request': request})
        
        return Response({
            'success': True,
            'events': serializer.data,
        })
        
    except Student.DoesNotExist:
        return Response(
            {'error': 'Student not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading upcoming events: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )