# assignments/views.py
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from django.db.models import Q
from django.utils import timezone
from datetime import datetime, timedelta

from registrar.models import Teacher, Course, CourseEnrollment, Student
from .models import Assignment, AssignmentSubmission
from .serializers import (
    AssignmentSerializer, 
    AssignmentCreateSerializer,
    AssignmentSubmissionSerializer
)

@api_view(['GET'])
def get_course_assignments(request, course_id):
    """Get all assignments for a specific course"""
    try:
        course = Course.objects.get(id=course_id)
        teacher_id = request.GET.get('teacher_id')
        
        if teacher_id:
            # Verify teacher teaches this course
            teacher = Teacher.objects.get(teacher_id=teacher_id)
            if course.teacher != teacher:
                return Response(
                    {'error': 'You are not assigned to teach this course'},
                    status=status.HTTP_403_FORBIDDEN
                )
        
        assignments = Assignment.objects.filter(
            course=course,
            is_active=True
        ).order_by('-created_at')
        
        # Filter by status if provided
        status_filter = request.GET.get('status')
        if status_filter == 'overdue':
            assignments = assignments.filter(due_date__lt=timezone.now())
        elif status_filter == 'active':
            assignments = assignments.filter(due_date__gte=timezone.now())
        elif status_filter == 'draft':
            assignments = assignments.filter(is_published=False)
        elif status_filter == 'published':
            assignments = assignments.filter(is_published=True)
        
        serializer = AssignmentSerializer(assignments, many=True)
        
        return Response({
            'success': True,
            'course': {
                'id': course.id,
                'code': course.code,
                'name': course.name,
            },
            'assignments': serializer.data,
            'counts': {
                'total': assignments.count(),
                'overdue': assignments.filter(due_date__lt=timezone.now()).count(),
                'active': assignments.filter(due_date__gte=timezone.now()).count(),
                'published': assignments.filter(is_published=True).count(),
            }
        })
        
    except Course.DoesNotExist:
        return Response(
            {'error': f'Course with ID {course_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading assignments: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

# assignments/views.py - UPDATE THESE FUNCTIONS

@api_view(['POST'])
def create_assignment(request, course_id, teacher_id):
    """Create a new assignment - COMPLETE WORKING VERSION"""
    try:
        print(f"🎯 Creating assignment for course {course_id}, teacher {teacher_id}")
        
        # Get course and teacher
        course = Course.objects.get(id=course_id)
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        if course.teacher != teacher:
            return Response(
                {'error': 'You are not assigned to teach this course'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Prepare data
        data = request.data.copy()
        
        print(f"📦 Raw data received: {data}")
        
        # Parse and validate due date
        if 'due_date' not in data:
            return Response(
                {'error': 'Due date is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        due_date_str = data['due_date']
        try:
            # Parse the date string
            if 'T' in due_date_str:
                # ISO format: "2024-01-01T10:00:00"
                if 'Z' in due_date_str:
                    due_date_str = due_date_str.replace('Z', '')
                if '+' in due_date_str:
                    due_date_str = due_date_str.split('+')[0]
                due_date = datetime.fromisoformat(due_date_str)
            else:
                # Simple format: "2024-01-01 10:00:00"
                due_date = datetime.strptime(due_date_str, '%Y-%m-%d %H:%M:%S')
            
            print(f"✅ Parsed due date: {due_date}")
            
            # Validate that due date is in the future
            if due_date <= datetime.now():
                return Response(
                    {'error': 'Due date must be in the future'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
        except ValueError as e:
            print(f"❌ Error parsing due date: {e}")
            return Response(
                {'error': f'Invalid due date format. Use: YYYY-MM-DD HH:MM:SS'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Parse submission deadline if provided
        submission_deadline = None
        if 'submission_deadline' in data and data['submission_deadline']:
            try:
                deadline_str = data['submission_deadline']
                if 'T' in deadline_str:
                    if 'Z' in deadline_str:
                        deadline_str = deadline_str.replace('Z', '')
                    if '+' in deadline_str:
                        deadline_str = deadline_str.split('+')[0]
                    submission_deadline = datetime.fromisoformat(deadline_str)
                else:
                    submission_deadline = datetime.strptime(deadline_str, '%Y-%m-%d %H:%M:%S')
            except ValueError:
                submission_deadline = None
        
        # Create the assignment directly with all required fields
        assignment = Assignment.objects.create(
            course=course,
            teacher=teacher,
            faculty=teacher.faculty,  # Get faculty from teacher
            title=data.get('title', 'Untitled Assignment'),
            description=data.get('description', ''),
            instructions=data.get('instructions'),
            total_points=int(data.get('total_points', 100)),
            due_date=due_date,
            submission_deadline=submission_deadline,
            is_published=data.get('is_published', True) in [True, 'true', 'True', 1],
            is_active=True,
            attachment=data.get('attachment')
        )
        
        print(f"✅ Assignment created successfully: {assignment.id}")
        
        # Use the serializer for response
        serializer = AssignmentSerializer(assignment)
        
        return Response({
            'success': True,
            'message': 'Assignment created successfully',
            'assignment': serializer.data
        }, status=status.HTTP_201_CREATED)
            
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
        print(f'❌ Error creating assignment: {e}')
        import traceback
        traceback.print_exc()
        return Response(
            {'error': f'Failed to create assignment: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['PUT', 'PATCH'])
def update_assignment(request, assignment_id, teacher_id):
    """Update an assignment"""
    try:
        assignment = Assignment.objects.get(id=assignment_id)
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Verify teacher owns this assignment
        if assignment.teacher != teacher:
            return Response(
                {'error': 'You can only update your own assignments'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        data = request.data.copy()
        
        # Handle date parsing for updates
        if 'due_date' in data and isinstance(data['due_date'], str):
            try:
                due_date_str = data['due_date']
                if 'T' in due_date_str:
                    naive_dt = datetime.fromisoformat(due_date_str.replace('Z', '+00:00'))
                else:
                    naive_dt = datetime.strptime(due_date_str, '%Y-%m-%d %H:%M:%S')
                aware_dt = timezone.make_aware(naive_dt, timezone.get_current_timezone())
                data['due_date'] = aware_dt
            except ValueError:
                # If parsing fails, keep the existing date
                del data['due_date']
        
        if 'submission_deadline' in data and data['submission_deadline'] and isinstance(data['submission_deadline'], str):
            try:
                deadline_str = data['submission_deadline']
                if 'T' in deadline_str:
                    naive_dt = datetime.fromisoformat(deadline_str.replace('Z', '+00:00'))
                else:
                    naive_dt = datetime.strptime(deadline_str, '%Y-%m-%d %H:%M:%S')
                aware_dt = timezone.make_aware(naive_dt, timezone.get_current_timezone())
                data['submission_deadline'] = aware_dt
            except ValueError:
                # If parsing fails, keep None or existing
                if data['submission_deadline'] == '':
                    data['submission_deadline'] = None
                else:
                    del data['submission_deadline']
        
        serializer = AssignmentCreateSerializer(
            assignment, 
            data=data, 
            partial=True,
            context={'teacher': teacher}
        )
        
        if serializer.is_valid():
            serializer.save()
            
            # Return updated assignment
            full_serializer = AssignmentSerializer(assignment)
            
            return Response({
                'success': True,
                'message': 'Assignment updated successfully',
                'assignment': full_serializer.data
            })
        else:
            return Response({
                'success': False,
                'errors': serializer.errors
            }, status=status.HTTP_400_BAD_REQUEST)
            
    except Assignment.DoesNotExist:
        return Response(
            {'error': f'Assignment with ID {assignment_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error updating assignment: {e}')
        return Response(
            {'error': f'Failed to update assignment: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def get_assignment_detail(request, assignment_id):
    """Get detailed information about a specific assignment"""
    try:
        assignment = Assignment.objects.select_related(
            'course', 'teacher', 'faculty'
        ).get(id=assignment_id)
        
        serializer = AssignmentSerializer(assignment)
        
        # Get student submissions if teacher is viewing
        teacher_id = request.GET.get('teacher_id')
        submissions = []
        
        if teacher_id:
            teacher = Teacher.objects.get(teacher_id=teacher_id)
            if assignment.teacher == teacher:
                # Get all submissions for this assignment
                submission_list = AssignmentSubmission.objects.filter(
                    assignment=assignment
                ).select_related('student')
                
                submission_serializer = AssignmentSubmissionSerializer(submission_list, many=True)
                submissions = submission_serializer.data
        
        # Get student count
        student_count = CourseEnrollment.objects.filter(
            course=assignment.course,
            is_active=True
        ).count()
        
        return Response({
            'success': True,
            'assignment': serializer.data,
            'submissions': submissions,
            'stats': {
                'student_count': student_count,
                'submitted_count': assignment.submissions_count,
                'pending_count': assignment.pending_submissions_count,
                'graded_count': assignment.submissions.filter(is_graded=True).count(),
                'late_count': assignment.submissions.filter(is_late=True).count(),
            }
        })
        
    except Assignment.DoesNotExist:
        return Response(
            {'error': f'Assignment with ID {assignment_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading assignment details: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )



@api_view(['DELETE'])
def delete_assignment(request, assignment_id, teacher_id):
    """Delete an assignment"""
    try:
        assignment = Assignment.objects.get(id=assignment_id)
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Verify teacher owns this assignment
        if assignment.teacher != teacher:
            return Response(
                {'error': 'You can only delete your own assignments'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        assignment_title = assignment.title
        assignment.delete()
        
        return Response({
            'success': True,
            'message': f'Assignment "{assignment_title}" deleted successfully'
        })
        
    except Assignment.DoesNotExist:
        return Response(
            {'error': f'Assignment with ID {assignment_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error deleting assignment: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_assignment_submissions(request, assignment_id, teacher_id):
    """Get all submissions for an assignment"""
    try:
        assignment = Assignment.objects.get(id=assignment_id)
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Verify teacher owns this assignment
        if assignment.teacher != teacher:
            return Response(
                {'error': 'You can only view submissions for your own assignments'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        submissions = AssignmentSubmission.objects.filter(
            assignment=assignment
        ).select_related('student').order_by('-submitted_at')
        
        # Filter by status if provided
        status_filter = request.GET.get('status')
        if status_filter == 'submitted':
            submissions = submissions.filter(is_submitted=True)
        elif status_filter == 'pending':
            submissions = submissions.filter(is_submitted=False)
        elif status_filter == 'graded':
            submissions = submissions.filter(is_graded=True)
        elif status_filter == 'ungraded':
            submissions = submissions.filter(is_submitted=True, is_graded=False)
        elif status_filter == 'late':
            submissions = submissions.filter(is_late=True)
        
        serializer = AssignmentSubmissionSerializer(submissions, many=True)
        
        # Get all enrolled students who haven't submitted
        enrolled_students = CourseEnrollment.objects.filter(
            course=assignment.course,
            is_active=True
        ).select_related('student')
        
        student_list = []
        for enrollment in enrolled_students:
            has_submitted = submissions.filter(student=enrollment.student, is_submitted=True).exists()
            student_list.append({
                'id': enrollment.student.id,
                'matricule': enrollment.student.matricule,
                'name': enrollment.student.full_name,
                'has_submitted': has_submitted,
                'submission': None  # Will be populated if submitted
            })
        
        return Response({
            'success': True,
            'assignment': {
                'id': assignment.id,
                'title': assignment.title,
                'course_code': assignment.course.code,
            },
            'submissions': serializer.data,
            'students': student_list,
            'stats': {
                'total_students': enrolled_students.count(),
                'submitted': submissions.filter(is_submitted=True).count(),
                'pending': enrolled_students.count() - submissions.filter(is_submitted=True).count(),
                'graded': submissions.filter(is_graded=True).count(),
                'late': submissions.filter(is_late=True).count(),
            }
        })
        
    except Assignment.DoesNotExist:
        return Response(
            {'error': f'Assignment with ID {assignment_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading submissions: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['POST'])
def grade_submission(request, submission_id, teacher_id):
    """Grade a student submission"""
    try:
        submission = AssignmentSubmission.objects.get(id=submission_id)
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Verify teacher owns this assignment
        if submission.assignment.teacher != teacher:
            return Response(
                {'error': 'You can only grade submissions for your own assignments'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        data = request.data
        
        # Validate grade
        if 'grade' not in data and 'points_awarded' not in data:
            return Response(
                {'error': 'Either grade or points_awarded is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Update submission
        if 'grade' in data:
            submission.grade = data['grade']
        if 'points_awarded' in data:
            submission.points_awarded = data['points_awarded']
        if 'feedback' in data:
            submission.feedback = data['feedback']
        
        submission.is_graded = True
        submission.graded_at = timezone.now()
        submission.graded_by = teacher
        submission.save()
        
        serializer = AssignmentSubmissionSerializer(submission)
        
        return Response({
            'success': True,
            'message': 'Submission graded successfully',
            'submission': serializer.data
        })
        
    except AssignmentSubmission.DoesNotExist:
        return Response(
            {'error': f'Submission with ID {submission_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error grading submission: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
    

# Add this to your existing assignments/views.py file
@api_view(['GET'])
def get_teacher_assignments(request, teacher_id):
    """Get all assignments created by a teacher across all courses"""
    try:
        print(f"📚 Getting assignments for teacher: {teacher_id}")
        
        # Get the teacher
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Get all assignments created by this teacher
        assignments = Assignment.objects.filter(
            teacher=teacher,
            is_active=True
        ).select_related('course', 'teacher').order_by('-created_at')
        
        # Apply filters if provided
        status_filter = request.GET.get('status')
        if status_filter == 'overdue':
            assignments = assignments.filter(due_date__lt=timezone.now())
        elif status_filter == 'active':
            assignments = assignments.filter(due_date__gte=timezone.now())
        elif status_filter == 'draft':
            assignments = assignments.filter(is_published=False)
        elif status_filter == 'published':
            assignments = assignments.filter(is_published=True)
        
        # Filter by course if provided
        course_id = request.GET.get('course_id')
        if course_id:
            assignments = assignments.filter(course_id=course_id)
        
        # Serialize the data
        serializer = AssignmentSerializer(assignments, many=True)
        
        # Get counts by course
        courses_with_assignments = {}
        for assignment in assignments:
            course_code = assignment.course.code
            if course_code not in courses_with_assignments:
                courses_with_assignments[course_code] = {
                    'id': assignment.course.id,
                    'code': assignment.course.code,
                    'name': assignment.course.name,
                    'count': 0
                }
            courses_with_assignments[course_code]['count'] += 1
        
        # Calculate overall statistics
        total_assignments = assignments.count()
        overdue_assignments = assignments.filter(due_date__lt=timezone.now()).count()
        active_assignments = assignments.filter(due_date__gte=timezone.now()).count()
        
        return Response({
            'success': True,
            'teacher': {
                'id': teacher.id,
                'teacher_id': teacher.teacher_id,
                'name': teacher.full_name,
            },
            'assignments': serializer.data,
            'courses': list(courses_with_assignments.values()),
            'stats': {
                'total': total_assignments,
                'overdue': overdue_assignments,
                'active': active_assignments,
                'published': assignments.filter(is_published=True).count(),
                'draft': assignments.filter(is_published=False).count(),
                'course_count': len(courses_with_assignments),
            }
        })
        
    except Teacher.DoesNotExist:
        return Response({
            'success': False,
            'error': f'Teacher with ID {teacher_id} not found'
        }, status=status.HTTP_404_NOT_FOUND)
    except Exception as e:
        print(f'❌ Error loading teacher assignments: {e}')
        import traceback
        traceback.print_exc()
        return Response({
            'success': False,
            'error': str(e)
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

