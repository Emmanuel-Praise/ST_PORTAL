# attendance/views.py
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from django.db.models import Count, Q
from django.utils import timezone
from datetime import datetime, timedelta
import json

from registrar.models import Course, Student, Teacher, CourseEnrollment
from .models import AttendanceRecord, StudentAttendance
from .serializers import (
    AttendanceRecordSerializer,
    StudentAttendanceSerializer,
    AttendanceCreateSerializer,
    StudentDepartmentSerializer,
)

@api_view(['GET'])
def get_course_students_by_department(request, course_id):
    """Get all students enrolled in a course, grouped by department"""
    try:
        course = Course.objects.get(id=course_id)
        
        # Get all enrolled students for this course
        enrollments = CourseEnrollment.objects.filter(
            course=course,
            is_active=True
        ).select_related('student', 'student__department')
        
        # Group students by department
        departments_data = {}
        for enrollment in enrollments:
            student = enrollment.student
            department_name = student.department.name if student.department else "Unknown"
            
            if department_name not in departments_data:
                departments_data[department_name] = {
                    'department': department_name,
                    'students': []
                }
            
            departments_data[department_name]['students'].append({
                'id': student.id,
                'matricule': student.matricule,
                'name': student.full_name,
                'department': department_name,
            })
        
        # Convert to list
        departments_list = list(departments_data.values())
        
        return Response({
            'success': True,
            'course': {
                'id': course.id,
                'code': course.code,
                'name': course.name,
            },
            'departments': departments_list,
            'total_students': sum(len(dept['students']) for dept in departments_list)
        })
        
    except Course.DoesNotExist:
        return Response(
            {'error': f'Course with ID {course_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading students: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['POST'])
def create_attendance(request, course_id, teacher_id):
    """Create attendance record for a course"""
    try:
        print(f"🎯 Creating attendance for course {course_id}, teacher {teacher_id}")
        
        course = Course.objects.get(id=course_id)
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Verify teacher teaches this course
        if course.teacher != teacher:
            return Response(
                {'error': 'You are not assigned to teach this course'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        serializer = AttendanceCreateSerializer(
            data=request.data,
            context={'course_id': course_id, 'teacher_id': teacher_id}
        )
        
        if serializer.is_valid():
            date = serializer.validated_data['date']
            attendances_data = serializer.validated_data['attendances']
            
            # Get enrolled students
            enrollments = CourseEnrollment.objects.filter(
                course=course,
                is_active=True
            ).select_related('student')
            
            total_students = enrollments.count()
            present_count = 0
            
            # Create attendance record
            attendance_record = AttendanceRecord.objects.create(
                course=course,
                teacher=teacher,
                date=date,
                total_students=total_students,
                present_count=0  # Will be updated
            )
            
            # Create individual attendance records
            for enrollment in enrollments:
                student = enrollment.student
                
                # Find attendance data for this student
                student_data = next(
                    (item for item in attendances_data if str(item.get('student_id')) == str(student.id)),
                    {'is_present': False}
                )
                
                is_present = student_data.get('is_present', False)
                
                if is_present:
                    present_count += 1
                
                # Create student attendance
                StudentAttendance.objects.create(
                    attendance_record=attendance_record,
                    student=student,
                    is_present=is_present,
                    department=student.department.name if student.department else "Unknown"
                )
            
            # Update attendance record with counts
            attendance_record.present_count = present_count
            attendance_record.save()
            
            # Get the created record with serializer
            record_serializer = AttendanceRecordSerializer(attendance_record)
            
            return Response({
                'success': True,
                'message': 'Attendance recorded successfully',
                'attendance': record_serializer.data
            }, status=status.HTTP_201_CREATED)
        else:
            return Response({
                'success': False,
                'errors': serializer.errors
            }, status=status.HTTP_400_BAD_REQUEST)
            
    except Course.DoesNotExist:
        return Response(
            {'error': f'Course with ID {course_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error creating attendance: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_attendance_records(request, course_id):
    """Get all attendance records for a course"""
    try:
        course = Course.objects.get(id=course_id)
        
        # Get attendance records
        records = AttendanceRecord.objects.filter(
            course=course
        ).order_by('-date')
        
        # Filter by date range if provided
        start_date = request.GET.get('start_date')
        end_date = request.GET.get('end_date')
        
        if start_date:
            records = records.filter(date__gte=start_date)
        if end_date:
            records = records.filter(date__lte=end_date)
        
        serializer = AttendanceRecordSerializer(records, many=True)
        
        return Response({
            'success': True,
            'course': {
                'id': course.id,
                'code': course.code,
                'name': course.name,
            },
            'attendance_records': serializer.data,
            'total_records': records.count(),
            'stats': {
                'total_students': records.aggregate(Count('total_students'))['total_students__count'] or 0,
                'avg_percentage': records.aggregate(avg=Count('percentage'))['avg'] or 0,
            }
        })
        
    except Course.DoesNotExist:
        return Response(
            {'error': f'Course with ID {course_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading attendance records: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_attendance_details(request, record_id):
    """Get detailed attendance for a specific record"""
    try:
        attendance_record = AttendanceRecord.objects.get(id=record_id)
        
        # Get all student attendances for this record
        student_attendances = StudentAttendance.objects.filter(
            attendance_record=attendance_record
        ).select_related('student', 'student__department')
        
        # Group by department
        departments_data = {}
        for attendance in student_attendances:
            department = attendance.department or "Unknown"
            
            if department not in departments_data:
                departments_data[department] = {
                    'department': department,
                    'students': [],
                    'present_count': 0,
                    'total_count': 0
                }
            
            departments_data[department]['students'].append({
                'id': attendance.student.id,
                'matricule': attendance.student.matricule,
                'name': attendance.student.full_name,
                'is_present': attendance.is_present,
            })
            
            departments_data[department]['total_count'] += 1
            if attendance.is_present:
                departments_data[department]['present_count'] += 1
        
        # Calculate percentages for each department
        for dept in departments_data.values():
            dept['percentage'] = (dept['present_count'] / dept['total_count'] * 100) if dept['total_count'] > 0 else 0
        
        # Convert to list
        departments_list = list(departments_data.values())
        
        # Serialize attendance record
        record_serializer = AttendanceRecordSerializer(attendance_record)
        
        return Response({
            'success': True,
            'attendance_record': record_serializer.data,
            'departments': departments_list,
            'total_departments': len(departments_list)
        })
        
    except AttendanceRecord.DoesNotExist:
        return Response(
            {'error': f'Attendance record with ID {record_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading attendance details: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_attendance_summary(request, course_id):
    """Get attendance summary for a course"""
    try:
        course = Course.objects.get(id=course_id)
        
        # Get all attendance records for the last 30 days
        thirty_days_ago = timezone.now().date() - timedelta(days=30)
        records = AttendanceRecord.objects.filter(
            course=course,
            date__gte=thirty_days_ago
        ).order_by('-date')
        
        # Calculate summary
        total_days = records.count()
        total_present = sum(record.present_count for record in records)
        total_possible = sum(record.total_students for record in records)
        avg_percentage = (total_present / total_possible * 100) if total_possible > 0 else 0
        
        # Get recent records
        recent_records = records[:10]  # Last 10 records
        
        # Serialize recent records
        recent_serializer = AttendanceRecordSerializer(recent_records, many=True)
        
        return Response({
            'success': True,
            'summary': {
                'total_days': total_days,
                'total_present': total_present,
                'total_possible': total_possible,
                'avg_percentage': round(avg_percentage, 1),
                'attendance_rate': f"{avg_percentage:.1f}%",
            },
            'recent_records': recent_serializer.data,
        })
        
    except Course.DoesNotExist:
        return Response(
            {'error': f'Course with ID {course_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading attendance summary: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )