# profiles/views_timetable.py
from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from django.db.models import Q

from registrar.models import Teacher, Course
from dean_api.models import Timetable

@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_teacher_schedule(request, teacher_id):
    """Get teacher's schedule from Timetable - SIMPLE VERSION"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Get all courses taught by this teacher
        teacher_courses = Course.objects.filter(teacher=teacher)
        course_ids = teacher_courses.values_list('id', flat=True)
        
        # Get timetable entries that include any of teacher's courses
        timetable_slots = Timetable.objects.filter(
            courses__id__in=course_ids
        ).distinct()
        
        schedule_by_day = {}
        days_order = ['Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday']
        
        # Initialize days
        for day in days_order:
            schedule_by_day[day] = []
        
        # Organize schedule by day
        for slot in timetable_slots:
            # Get courses for this teacher in this slot
            teacher_courses_in_slot = slot.courses.filter(teacher=teacher)
            
            for course in teacher_courses_in_slot:
                schedule_item = {
                    'id': slot.id,
                    'time_slot': slot.time_slot,
                    'hall': slot.hall,
                    'course': {
                        'id': course.id,
                        'code': course.code,
                        'name': course.name,
                        'teacher': course.teacher.full_name,
                    },
                    'faculty': slot.faculty.name if slot.faculty else None,
                }
                schedule_by_day[slot.day].append(schedule_item)
        
        # Sort each day by time slot
        time_slot_order = {
            '08:00-10:00': 1,
            '10:00-12:00': 2,
            '13:00-15:00': 3,
            '15:00-17:00': 4,
        }
        
        for day in schedule_by_day:
            schedule_by_day[day].sort(key=lambda x: time_slot_order.get(x['time_slot'], 99))
        
        return Response({
            'success': True,
            'teacher_id': teacher_id,
            'teacher_name': teacher.full_name,
            'schedule': schedule_by_day,
        })
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_teacher_schedule_by_day(request, teacher_id, day):
    """Get teacher's schedule for a specific day"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Get all courses taught by this teacher
        teacher_courses = Course.objects.filter(teacher=teacher)
        course_ids = teacher_courses.values_list('id', flat=True)
        
        # Get timetable entries for specific day
        timetable_slots = Timetable.objects.filter(
            day=day,
            courses__id__in=course_ids
        ).distinct()
        
        schedule_items = []
        for slot in timetable_slots:
            # Get courses for this teacher in this slot
            teacher_courses_in_slot = slot.courses.filter(teacher=teacher)
            
            for course in teacher_courses_in_slot:
                schedule_items.append({
                    'id': slot.id,
                    'time_slot': slot.time_slot,
                    'hall': slot.hall,
                    'course': {
                        'id': course.id,
                        'code': course.code,
                        'name': course.name,
                        'teacher': course.teacher.full_name,
                        'credits': course.credits,
                        'level': course.level,
                    },
                    'faculty': slot.faculty.name if slot.faculty else None,
                })
        
        # Sort by time slot
        time_slot_order = {
            '08:00-10:00': 1,
            '10:00-12:00': 2,
            '13:00-15:00': 3,
            '15:00-17:00': 4,
        }
        schedule_items.sort(key=lambda x: time_slot_order.get(x['time_slot'], 99))
        
        return Response({
            'success': True,
            'teacher_id': teacher_id,
            'teacher_name': teacher.full_name,
            'day': day,
            'schedule': schedule_items,
            'count': len(schedule_items)
        })
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )