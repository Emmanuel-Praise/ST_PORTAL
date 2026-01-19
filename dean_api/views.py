# dean_api/views.py - SIMPLE VERSION WITHOUT AUTHENTICATION
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from django.db.models import Count
from registrar.models import Student, Teacher, Dean
from core.models import Faculty, Department
from django.contrib.auth import get_user_model
from dean_api.models import Announcement
from dean_api.serializers import (
    DeanSerializer, StudentSerializer, TeacherSerializer,
    AnnouncementSerializer
)


from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated

# ========== SIMPLE GET DATA ENDPOINTS ==========

@api_view(['GET'])
def get_dean_profile(request, dean_id):
    """Get dean by ID - public endpoint"""
    try:
        print(f"🔍 Looking for dean with ID: {dean_id}")
        
        dean = Dean.objects.get(dean_id=dean_id)
        print(f"✅ Dean found: {dean.first_name} {dean.last_name}")
        
        serializer = DeanSerializer(dean)
        return Response(serializer.data)
        
    except Dean.DoesNotExist:
        print(f"❌ Dean {dean_id} not found")
        return Response(
            {
                'error': f'Dean with ID "{dean_id}" not found',
                'available_deans': list(Dean.objects.values_list('dean_id', flat=True))
            },
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f"❌ Error in get_dean_profile: {e}")
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_dean_dashboard(request, dean_id):
    """Get dashboard data for a dean - public endpoint"""
    try:
        print(f"📊 Getting dashboard for dean: {dean_id}")
        
        # Get dean
        dean = Dean.objects.get(dean_id=dean_id)
        faculty = dean.faculty
        
        print(f"✅ Dean found: {dean.full_name}, Faculty: {faculty.name}")
        
        # Get counts
        student_count = Student.objects.filter(faculty=faculty).count()
        teacher_count = Teacher.objects.filter(faculty=faculty).count()
        
        # Get courses count (you need to implement this in your model)
        # course_count = Course.objects.filter(faculty=faculty).count()
        
        # Get departments in faculty
        department_count = Department.objects.filter(faculty=faculty).count()
        departments = Department.objects.filter(faculty=faculty).values('id', 'name', 'code')[:10]
        
        # Get recent announcements for faculty
        recent_announcements = Announcement.objects.filter(
            faculty=faculty
        ).order_by('-date_posted')[:5].values('id', 'title', 'message', 'date_posted', 'author__first_name', 'author__last_name')
        
        # Prepare response
        data = {
            'dean': {
                'id': dean.id,
                'dean_id': dean.dean_id,
                'first_name': dean.first_name,
                'last_name': dean.last_name,
                'full_name': dean.full_name,
                'title': dean.title,
                'email': dean.email,
                'phone': dean.phone,
            },
            'faculty': {
                'id': faculty.id,
                'name': faculty.name,
                'code': faculty.code,
                'dean_name': dean.full_name,
            },
            'stats': {
                'students': student_count,
                'teachers': teacher_count,
                'departments': department_count,
                'courses': 0,  # Update this when you have Course model
            },
            'departments': list(departments),
            'recent_announcements': list(recent_announcements),
        }
        
        print(f"✅ Dashboard data prepared: {student_count} students, {teacher_count} teachers")
        return Response(data)
        
    except Dean.DoesNotExist:
        print(f"❌ Dean {dean_id} not found")
        return Response(
            {
                'error': f'Dean with ID "{dean_id}" not found',
                'available_deans': list(Dean.objects.values_list('dean_id', flat=True))
            },
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f"❌ Error in get_dean_dashboard: {e}")
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_faculty_students(request, faculty_id):
    """Get all students in a faculty"""
    try:
        faculty = Faculty.objects.get(id=faculty_id)
        students = Student.objects.filter(faculty=faculty).select_related('department')
        
        # Get unique departments and levels for filtering
        departments = students.values('department__id', 'department__name').distinct()
        levels = students.values('level').distinct().order_by('level')
        
        # Get search query
        search = request.GET.get('search', '')
        if search:
            students = students.filter(
                matricule__icontains=search
            ) | students.filter(
                first_name__icontains=search
            ) | students.filter(
                last_name__icontains=search
            ) | students.filter(
                email__icontains=search
            )
        
        # Apply filters
        department_id = request.GET.get('department_id')
        if department_id:
            students = students.filter(department_id=department_id)
        
        level = request.GET.get('level')
        if level:
            students = students.filter(level=level)
        
        # Serialize data
        serializer = StudentSerializer(students, many=True)
        
        response_data = {
            'faculty': {
                'id': faculty.id,
                'name': faculty.name,
                'code': faculty.code,
            },
            'students': serializer.data,
            'filters': {
                'departments': list(departments),
                'levels': list(levels),
            },
            'total_students': students.count(),
        }
        
        return Response(response_data)
        
    except Faculty.DoesNotExist:
        return Response(
            {'error': f'Faculty with ID {faculty_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading students: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_faculty_teachers(request, faculty_id):
    """Get all teachers in a faculty"""
    try:
        faculty = Faculty.objects.get(id=faculty_id)
        teachers = Teacher.objects.filter(faculty=faculty)
        
        # Get search query
        search = request.GET.get('search', '')
        if search:
            teachers = teachers.filter(
                teacher_id__icontains=search
            ) | teachers.filter(
                first_name__icontains=search
            ) | teachers.filter(
                last_name__icontains=search
            ) | teachers.filter(
                email__icontains=search
            )
        
        serializer = TeacherSerializer(teachers, many=True)
        
        response_data = {
            'faculty': {
                'id': faculty.id,
                'name': faculty.name,
                'code': faculty.code,
            },
            'teachers': serializer.data,
            'total_teachers': teachers.count(),
        }
        
        return Response(response_data)
        
    except Faculty.DoesNotExist:
        return Response(
            {'error': f'Faculty with ID {faculty_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading teachers: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_faculty_announcements(request, faculty_id):
    """Get announcements for a faculty"""
    try:
        faculty = Faculty.objects.get(id=faculty_id)
        announcements = Announcement.objects.filter(faculty=faculty).order_by('-date_posted')
        
        serializer = AnnouncementSerializer(announcements, many=True)
        
        response_data = {
            'faculty': {
                'id': faculty.id,
                'name': faculty.name,
                'code': faculty.code,
            },
            'announcements': serializer.data,
            'total_announcements': announcements.count(),
        }
        
        return Response(response_data)
        
    except Faculty.DoesNotExist:
        return Response(
            {'error': f'Faculty with ID {faculty_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading announcements: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_student_by_matricule(request, matricule):
    """Get student by matricule"""
    try:
        student = Student.objects.get(matricule=matricule)
        serializer = StudentSerializer(student)
        return Response(serializer.data)
    except Student.DoesNotExist:
        return Response(
            {'error': f'Student with matricule {matricule} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading student: $e')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_teacher_by_id(request, teacher_id):
    """Get teacher by ID"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        serializer = TeacherSerializer(teacher)
        return Response(serializer.data)
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading teacher: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_faculty_departments(request, faculty_id):
    """Get departments in a faculty"""
    try:
        faculty = Faculty.objects.get(id=faculty_id)
        departments = Department.objects.filter(faculty=faculty).values('id', 'name', 'code')
        
        # Get student counts per department
        departments_with_counts = []
        for dept in departments:
            student_count = Student.objects.filter(
                faculty=faculty, 
                department_id=dept['id']
            ).count()
            
            departments_with_counts.append({
                **dept,
                'student_count': student_count,
            })
        
        response_data = {
            'faculty': {
                'id': faculty.id,
                'name': faculty.name,
                'code': faculty.code,
            },
            'departments': departments_with_counts,
            'total_departments': len(departments_with_counts),
        }
        
        return Response(response_data)
        
    except Faculty.DoesNotExist:
        return Response(
            {'error': f'Faculty with ID {faculty_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading departments: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def list_all_deans(request):
    """List all deans for debugging"""
    deans = Dean.objects.all().values('dean_id', 'first_name', 'last_name', 'email', 'faculty__name')
    
    return Response({
        'total_deans': deans.count(),
        'deans': list(deans),
        'message': 'All deans from registrar.models.Dean'
    })


# Add these imports at the top if not already present
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from django.contrib.auth.hashers import make_password
User = get_user_model()

# Add these view functions
# dean_api/views.py - Update the update_dean_profile function

@api_view(['PUT'])
def update_dean_profile(request, dean_id):
    """Update dean profile information"""
    try:
        print(f"📝 Updating profile for dean: {dean_id}")
        
        # Get the dean
        dean = Dean.objects.get(dean_id=dean_id)
        
        # Get update data from request
        data = request.data
        
        # Find the corresponding User by dean_id
        try:
            user = User.objects.get(dean_id=dean_id)
            user_needs_update = True
        except User.DoesNotExist:
            # Try to find by email as fallback
            try:
                user = User.objects.get(email=dean.email)
                user_needs_update = True
            except User.DoesNotExist:
                user_needs_update = False
                print(f"⚠️ No corresponding User found for dean {dean_id}")
        
        # Update dean fields if provided
        if 'first_name' in data:
            dean.first_name = data['first_name']
            print(f"  Updated first_name: {dean.first_name}")
            
            # Also update the User if it exists
            if user_needs_update:
                user.first_name = data['first_name']
        
        if 'last_name' in data:
            dean.last_name = data['last_name']
            print(f"  Updated last_name: {dean.last_name}")
            
            # Also update the User if it exists
            if user_needs_update:
                user.last_name = data['last_name']
        
        if 'email' in data:
            new_email = data['email']
            
            # Check if email already exists for another user
            if user_needs_update:
                if User.objects.filter(email=new_email).exclude(id=user.id).exists():
                    return Response(
                        {'error': 'Email already registered by another user'},
                        status=status.HTTP_400_BAD_REQUEST
                    )
            
            dean.email = new_email
            print(f"  Updated email: {dean.email}")
            
            # Also update the User if it exists
            if user_needs_update:
                user.email = new_email
        
        if 'phone' in data:
            dean.phone = data['phone']
            print(f"  Updated phone: {dean.phone}")
            
            # Also update the User if it exists
            if user_needs_update:
                user.phone = data['phone']
        
        # Save both dean and user
        dean.save()
        if user_needs_update:
            user.save()
            print(f"✅ Updated corresponding User: {user.username}")
        
        # Return updated dean data
        serializer = DeanSerializer(dean)
        print(f"✅ Dean profile updated successfully")
        
        return Response(serializer.data)
        
    except Dean.DoesNotExist:
        return Response(
            {'error': f'Dean with ID {dean_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f"❌ Error updating dean profile: {e}")
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
def change_dean_password(request, dean_id):
    """Change dean password - update both Dean and User"""
    try:
        print(f"🔐 Changing password for dean: {dean_id}")
        
        # Get the dean
        dean = Dean.objects.get(dean_id=dean_id)
        
        # Get password data from request
        data = request.data
        current_password = data.get('current_password')
        new_password = data.get('new_password')
        
        if not current_password or not new_password:
            return Response(
                {'error': 'Both current_password and new_password are required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Find the corresponding User
        try:
            # First try to find by dean_id
            user = User.objects.get(dean_id=dean_id)
        except User.DoesNotExist:
            # Try by email as fallback
            try:
                user = User.objects.get(email=dean.email)
            except User.DoesNotExist:
                return Response(
                    {'error': 'No user account found for this dean'},
                    status=status.HTTP_400_BAD_REQUEST
                )
        
        # Verify current password
        if not user.check_password(current_password):
            return Response(
                {'error': 'Current password is incorrect'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Check if new password is different
        if user.check_password(new_password):
            return Response(
                {'error': 'New password must be different from current password'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Update password
        user.set_password(new_password)
        user.save()
        
        # Optionally: Log the password change in Dean record
        # dean.password_changed_at = timezone.now()
        # dean.save()
        
        print(f"✅ Password changed successfully for dean: {dean_id}")
        
        return Response({
            'success': True,
            'message': 'Password changed successfully'
        })
        
    except Dean.DoesNotExist:
        return Response(
            {'error': f'Dean with ID {dean_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f"❌ Error changing password: {e}")
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
    try:
        print(f"🔐 Changing password for dean: {dean_id}")
        
        # Get the dean
        dean = Dean.objects.get(dean_id=dean_id)
        
        # Get password data from request
        data = request.data
        current_password = data.get('current_password')
        new_password = data.get('new_password')
        
        if not current_password or not new_password:
            return Response(
                {'error': 'Both current_password and new_password are required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Check if dean has a linked user account
        if not dean.user_account:
            return Response(
                {'error': 'No user account linked to this dean'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Verify current password
        user = dean.user_account
        if not user.check_password(current_password):
            return Response(
                {'error': 'Current password is incorrect'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Check if new password is different
        if user.check_password(new_password):
            return Response(
                {'error': 'New password must be different from current password'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Update password
        user.set_password(new_password)
        user.save()
        
        print(f"✅ Password changed successfully for dean: {dean_id}")
        
        return Response({
            'success': True,
            'message': 'Password changed successfully'
        })
        
    except Dean.DoesNotExist:
        return Response(
            {'error': f'Dean with ID {dean_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f"❌ Error changing password: {e}")
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
    

# Add this helper function in dean_api/views.py

def sync_dean_to_user(dean):
    """Sync Dean data to corresponding User account"""
    try:
        # Try to find user by dean_id first
        try:
            user = User.objects.get(dean_id=dean.dean_id)
        except User.DoesNotExist:
            # Try by email
            try:
                user = User.objects.get(email=dean.email)
            except User.DoesNotExist:
                print(f"⚠️ No User found for dean {dean.dean_id}")
                return None
        
        # Sync data from dean to user
        user.first_name = dean.first_name
        user.last_name = dean.last_name
        user.email = dean.email
        user.phone = dean.phone
        
        # Ensure role is correct
        if user.role != 'dean':
            user.role = 'dean'
        
        # Ensure dean_id is set
        if not user.dean_id or user.dean_id != dean.dean_id:
            user.dean_id = dean.dean_id
        
        user.save()
        print(f"✅ Synced dean {dean.dean_id} to User {user.username}")
        return user
        
    except Exception as e:
        print(f"❌ Error syncing dean to user: {e}")
        return None


# Then update the update_dean_profile function to use this:
@api_view(['PUT'])
def update_dean_profile(request, dean_id):
    """Update dean profile information"""
    try:
        print(f"📝 Updating profile for dean: {dean_id}")
        
        # Get the dean
        dean = Dean.objects.get(dean_id=dean_id)
        
        # Get update data from request
        data = request.data
        
        # Update fields if provided
        if 'first_name' in data:
            dean.first_name = data['first_name']
            print(f"  Updated first_name: {dean.first_name}")
        
        if 'last_name' in data:
            dean.last_name = data['last_name']
            print(f"  Updated last_name: {dean.last_name}")
        
        if 'email' in data:
            new_email = data['email']
            
            # Check if email already exists for another user
            if User.objects.filter(email=new_email).exclude(dean_id=dean_id).exists():
                return Response(
                    {'error': 'Email already registered by another user'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            dean.email = new_email
            print(f"  Updated email: {dean.email}")
        
        if 'phone' in data:
            dean.phone = data['phone']
            print(f"  Updated phone: {dean.phone}")
        
        # Save dean changes
        dean.save()
        
        # Sync changes to User account
        sync_dean_to_user(dean)
        
        # Return updated dean data
        serializer = DeanSerializer(dean)
        print(f"✅ Dean profile updated successfully")
        
        return Response(serializer.data)
        
    except Dean.DoesNotExist:
        return Response(
            {'error': f'Dean with ID {dean_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f"❌ Error updating dean profile: {e}")
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
    

# Add this import at the top of dean_api/views.py if not present
from django.db.models import Q

# Add this view function to dean_api/views.py
# Add this to your dean_api/views.py

@api_view(['GET'])
def get_current_dean_teachers(request):
    """Get teachers for the current dean's faculty"""
    try:
        # First get the dean ID from the request (for now, use query param)
        dean_id = request.GET.get('dean_id')
        
        if not dean_id:
            # Try to get from authenticated user if available
            if hasattr(request, 'user') and request.user.is_authenticated:
                if hasattr(request.user, 'dean_id') and request.user.dean_id:
                    dean_id = request.user.dean_id
                else:
                    # Fallback: get dean ID from URL parameter
                    return Response(
                        {'error': 'dean_id parameter is required'},
                        status=status.HTTP_400_BAD_REQUEST
                    )
            else:
                return Response(
                    {'error': 'dean_id parameter is required'},
                    status=status.HTTP_400_BAD_REQUEST
                )
        
        print(f"🔍 Getting teachers for dean: {dean_id}")
        
        # Get the dean
        try:
            dean = Dean.objects.get(dean_id=dean_id)
        except Dean.DoesNotExist:
            return Response(
                {'error': f'Dean with ID {dean_id} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        faculty = dean.faculty
        print(f"✅ Dean found: {dean.full_name}, Faculty: {faculty.name}")
        
        # Get teachers in the faculty
        teachers = Teacher.objects.filter(faculty=faculty).order_by('last_name', 'first_name')
        
        # Apply search filter if provided
        search = request.GET.get('search', '')
        if search:
            teachers = teachers.filter(
                Q(teacher_id__icontains=search) |
                Q(first_name__icontains=search) |
                Q(last_name__icontains=search) |
                Q(email__icontains=search)
            )
        
        # Apply gender filter if provided
        gender = request.GET.get('gender')
        if gender in ['M', 'F']:
            teachers = teachers.filter(gender=gender)
        
        # Serialize the data
        serializer = TeacherSerializer(teachers, many=True)
        
        response_data = {
            'success': True,
            'faculty': {
                'id': faculty.id,
                'name': faculty.name,
                'code': faculty.code,
            },
            'teachers': serializer.data,
            'total': teachers.count(),
            'search_applied': search if search else None,
            'gender_filter': gender if gender else None,
        }
        
        print(f"✅ Returning {teachers.count()} teachers")
        return Response(response_data)
        
    except Exception as e:
        print(f'❌ Error in get_current_dean_teachers: {str(e)}')
        return Response(
            {'error': f'Failed to load teachers: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

# Add this view for getting a specific teacher
@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_teacher_details(request, teacher_id):
    """Get detailed information for a specific teacher"""
    try:
        user = request.user
        
        if user.role != 'dean':
            return Response(
                {'error': 'User is not a dean'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Get the teacher
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Verify the teacher is in the dean's faculty
        if user.dean_id:
            dean = Dean.objects.get(dean_id=user.dean_id)
        else:
            dean = Dean.objects.get(email=user.email)
        
        if teacher.faculty != dean.faculty:
            return Response(
                {'error': 'Teacher not in your faculty'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        serializer = TeacherSerializer(teacher)
        return Response({
            'success': True,
            'teacher': serializer.data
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
    


    # Add these imports at the top of dean_api/views.py
from registrar.models import Course

# Add these view functions to dean_api/views.py

@api_view(['GET'])
def get_current_dean_courses(request):
    """Get courses for current dean's faculty"""
    try:
        dean_id = request.GET.get('dean_id')
        
        if not dean_id:
            return Response(
                {'error': 'dean_id parameter is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        print(f"📚 Getting courses for dean: {dean_id}")
        
        # Get the dean
        try:
            dean = Dean.objects.get(dean_id=dean_id)
        except Dean.DoesNotExist:
            return Response(
                {'error': f'Dean with ID {dean_id} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        faculty = dean.faculty
        print(f"✅ Dean found: {dean.full_name}, Faculty: {faculty.name}")
        
        # Get courses for this faculty
        courses = Course.objects.filter(faculty=faculty).select_related(
            'teacher', 'department'
        ).order_by('code')
        
        # Apply search filter if provided
        search = request.GET.get('search', '')
        if search:
            courses = courses.filter(
                Q(code__icontains=search) |
                Q(name__icontains=search) |
                Q(teacher__first_name__icontains=search) |
                Q(teacher__last_name__icontains=search)
            )
        
        # Apply level filter if provided
        level = request.GET.get('level')
        if level in ['100', '200', '300', '400', '500']:
            courses = courses.filter(level=level)
        
        # Apply department filter if provided
        department_id = request.GET.get('department_id')
        if department_id:
            courses = courses.filter(department_id=department_id)
        
        # Serialize data
        course_data = []
        for course in courses:
            course_data.append({
                'id': course.id,
                'code': course.code,
                'name': course.name,
                'teacher': {
                    'id': course.teacher.id,
                    'teacher_id': course.teacher.teacher_id,
                    'full_name': course.teacher.full_name,
                    'title': course.teacher.title,
                },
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
                'hours': course.hours,
                'credits': course.credits,
                'level': course.level,
                'created_at': course.created_at,
            })
        
        # Get departments for filter options
        departments = Department.objects.filter(faculty=faculty).values('id', 'name')
        
        response_data = {
            'success': True,
            'faculty': {
                'id': faculty.id,
                'name': faculty.name,
                'code': faculty.code,
            },
            'courses': course_data,
            'total': courses.count(),
            'filter_options': {
                'departments': list(departments),
                'levels': ['100', '200', '300', '400', '500'],
            },
            'filters_applied': {
                'search': search if search else None,
                'level': level if level else None,
                'department_id': department_id if department_id else None,
            }
        }
        
        print(f"✅ Returning {courses.count()} courses")
        return Response(response_data)
        
    except Exception as e:
        print(f'❌ Error getting courses: {str(e)}')
        return Response(
            {'error': f'Failed to load courses: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
def create_course(request):
    """Create a new course"""
    try:
        print("📝 Creating new course...")
        data = request.data
        
        # Validate required fields
        required_fields = ['code', 'name', 'teacher_id', 'department_id', 'faculty_id', 'hours', 'credits', 'level']
        for field in required_fields:
            if field not in data:
                return Response(
                    {'error': f'{field.replace("_", " ").title()} is required'},
                    status=status.HTTP_400_BAD_REQUEST
                )
        
        # Check if course code already exists
        if Course.objects.filter(code=data['code']).exists():
            return Response(
                {'error': f'Course with code {data["code"]} already exists'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Check if course name already exists
        if Course.objects.filter(name=data['name']).exists():
            return Response(
                {'error': f'Course with name {data["name"]} already exists'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Validate teacher exists
        try:
            teacher = Teacher.objects.get(id=data['teacher_id'])
        except Teacher.DoesNotExist:
            return Response(
                {'error': f'Teacher with ID {data["teacher_id"]} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Validate department exists
        try:
            department = Department.objects.get(id=data['department_id'])
        except Department.DoesNotExist:
            return Response(
                {'error': f'Department with ID {data["department_id"]} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Validate faculty exists
        try:
            faculty = Faculty.objects.get(id=data['faculty_id'])
        except Faculty.DoesNotExist:
            return Response(
                {'error': f'Faculty with ID {data["faculty_id"]} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Create the course
        course = Course.objects.create(
            code=data['code'].upper(),
            name=data['name'],
            teacher=teacher,
            department=department,
            faculty=faculty,
            hours=data['hours'],
            credits=int(data['credits']),
            level=data['level']
        )
        
        # Prepare response
        response_data = {
            'success': True,
            'message': 'Course created successfully',
            'course': {
                'id': course.id,
                'code': course.code,
                'name': course.name,
                'teacher': {
                    'id': course.teacher.id,
                    'teacher_id': course.teacher.teacher_id,
                    'full_name': course.teacher.full_name,
                },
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
                'hours': course.hours,
                'credits': course.credits,
                'level': course.level,
            }
        }
        
        print(f"✅ Course created: {course.code} - {course.name}")
        return Response(response_data, status=status.HTTP_201_CREATED)
        
    except Exception as e:
        print(f'❌ Error creating course: {str(e)}')
        return Response(
            {'error': f'Failed to create course: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def get_course_form_data(request):
    """Get data needed for course form (teachers, departments for a faculty)"""
    try:
        faculty_id = request.GET.get('faculty_id')
        
        if not faculty_id:
            return Response(
                {'error': 'faculty_id parameter is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        try:
            faculty = Faculty.objects.get(id=faculty_id)
        except Faculty.DoesNotExist:
            return Response(
                {'error': f'Faculty with ID {faculty_id} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Get teachers in faculty
        teachers = Teacher.objects.filter(faculty=faculty).values('id', 'teacher_id', 'first_name', 'last_name', 'title')
        
        # Get departments in faculty
        departments = Department.objects.filter(faculty=faculty).values('id', 'name', 'code')
        
        response_data = {
            'success': True,
            'faculty': {
                'id': faculty.id,
                'name': faculty.name,
                'code': faculty.code,
            },
            'teachers': [
                {
                    'id': teacher['id'],
                    'teacher_id': teacher['teacher_id'],
                    'full_name': f"{teacher['title']} {teacher['first_name']} {teacher['last_name']}",
                    'display': f"{teacher['teacher_id']} - {teacher['title']} {teacher['first_name']} {teacher['last_name']}",
                }
                for teacher in teachers
            ],
            'departments': list(departments),
            'hours_options': ['2 Hours', '4 Hours', '6 Hours', '8 Hours', '10 Hours'],
            'level_options': [
                {'value': '100', 'label': '100 Level'},
                {'value': '200', 'label': '200 Level'},
                {'value': '300', 'label': '300 Level'},
                {'value': '400', 'label': '400 Level'},
                {'value': '500', 'label': '500 Level'},
            ],
        }
        
        print(f"✅ Form data loaded: {len(teachers)} teachers, {len(departments)} departments")
        return Response(response_data)
        
    except Exception as e:
        print(f'❌ Error getting form data: {str(e)}')
        return Response(
            {'error': f'Failed to load form data: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
    

    # Add these imports if not present
from dean_api.models import Timetable

# Add these view functions to dean_api/views.py

@api_view(['GET'])
def get_current_dean_timetable(request):
    """Get timetable for current dean's faculty"""
    try:
        dean_id = request.GET.get('dean_id')
        
        if not dean_id:
            return Response(
                {'error': 'dean_id parameter is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        print(f"📅 Getting timetable for dean: {dean_id}")
        
        # Get the dean
        try:
            dean = Dean.objects.get(dean_id=dean_id)
        except Dean.DoesNotExist:
            return Response(
                {'error': f'Dean with ID {dean_id} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        faculty = dean.faculty
        print(f"✅ Dean found: {dean.full_name}, Faculty: {faculty.name}")
        
        # Get timetable for this faculty
        timetable_entries = Timetable.objects.filter(
            faculty=faculty
        ).prefetch_related('courses').order_by('day', 'time_slot')
        
        # Group timetable by day and time slot
        timetable_data = []
        days_order = ['Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday']
        time_slots_order = ['08:00-10:00', '10:00-12:00', '13:00-15:00', '15:00-17:00']
        
        for day in days_order:
            for time_slot in time_slots_order:
                entries = timetable_entries.filter(day=day, time_slot=time_slot)
                if entries.exists():
                    for entry in entries:
                        courses_data = []
                        for course in entry.courses.all():
                            courses_data.append({
                                'id': course.id,
                                'code': course.code,
                                'name': course.name,
                                'teacher': {
                                    'id': course.teacher.id,
                                    'teacher_id': course.teacher.teacher_id,
                                    'full_name': course.teacher.full_name,
                                    'title': course.teacher.title,
                                },
                                'credits': course.credits,
                                'hours': course.hours,
                            })
                        
                        timetable_data.append({
                            'id': entry.id,
                            'day': entry.day,
                            'time_slot': entry.time_slot,
                            'hall': entry.hall,
                            'courses': courses_data,
                        })
        
        response_data = {
            'success': True,
            'faculty': {
                'id': faculty.id,
                'name': faculty.name,
                'code': faculty.code,
            },
            'timetable': timetable_data,
            'total_entries': len(timetable_data),
            'days': days_order,
            'time_slots': time_slots_order,
        }
        
        print(f"✅ Returning {len(timetable_data)} timetable entries")
        return Response(response_data)
        
    except Exception as e:
        print(f'❌ Error getting timetable: {str(e)}')
        return Response(
            {'error': f'Failed to load timetable: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
def add_timetable_entry(request):
    """Add a new timetable entry"""
    try:
        print("📝 Adding new timetable entry...")
        data = request.data
        
        # Validate required fields
        required_fields = ['faculty_id', 'day', 'time_slot', 'hall', 'course_ids']
        for field in required_fields:
            if field not in data:
                return Response(
                    {'error': f'{field.replace("_", " ").title()} is required'},
                    status=status.HTTP_400_BAD_REQUEST
                )
        
        # Validate day
        valid_days = ['Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday']
        if data['day'] not in valid_days:
            return Response(
                {'error': f'Invalid day. Must be one of: {", ".join(valid_days)}'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Validate time slot
        valid_time_slots = ['08:00-10:00', '10:00-12:00', '12:00-14:00', '14:00-16:00', '16:00-18:00']
        if data['time_slot'] not in valid_time_slots:
            return Response(
                {'error': f'Invalid time slot. Must be one of: {", ".join(valid_time_slots)}'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Validate faculty exists
        try:
            faculty = Faculty.objects.get(id=data['faculty_id'])
        except Faculty.DoesNotExist:
            return Response(
                {'error': f'Faculty with ID {data["faculty_id"]} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Check if timetable entry already exists for same day, time, hall
        if Timetable.objects.filter(
            faculty=faculty,
            day=data['day'],
            time_slot=data['time_slot'],
            hall=data['hall']
        ).exists():
            return Response(
                {'error': 'Timetable entry already exists for this day, time and hall'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Validate courses exist
        course_ids = data['course_ids']
        courses = []
        for course_id in course_ids:
            try:
                course = Course.objects.get(id=course_id)
                courses.append(course)
            except Course.DoesNotExist:
                return Response(
                    {'error': f'Course with ID {course_id} not found'},
                    status=status.HTTP_404_NOT_FOUND
                )
        
        # Create the timetable entry
        timetable_entry = Timetable.objects.create(
            faculty=faculty,
            day=data['day'],
            time_slot=data['time_slot'],
            hall=data['hall']
        )
        
        # Add courses to the timetable entry
        timetable_entry.courses.set(courses)
        
        # Prepare response
        courses_data = []
        for course in courses:
            courses_data.append({
                'id': course.id,
                'code': course.code,
                'name': course.name,
                'teacher': {
                    'id': course.teacher.id,
                    'teacher_id': course.teacher.teacher_id,
                    'full_name': course.teacher.full_name,
                },
            })
        
        response_data = {
            'success': True,
            'message': 'Timetable entry added successfully',
            'timetable_entry': {
                'id': timetable_entry.id,
                'day': timetable_entry.day,
                'time_slot': timetable_entry.time_slot,
                'hall': timetable_entry.hall,
                'courses': courses_data,
            }
        }
        
        print(f"✅ Timetable entry created: {timetable_entry.day} {timetable_entry.time_slot}")
        return Response(response_data, status=status.HTTP_201_CREATED)
        
    except Exception as e:
        print(f'❌ Error adding timetable entry: {str(e)}')
        return Response(
            {'error': f'Failed to add timetable entry: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['DELETE'])
def delete_timetable_entry(request, entry_id):
    """Delete a timetable entry"""
    try:
        print(f"🗑️ Deleting timetable entry: {entry_id}")
        
        timetable_entry = Timetable.objects.get(id=entry_id)
        timetable_entry.delete()
        
        return Response({
            'success': True,
            'message': 'Timetable entry deleted successfully',
        })
        
    except Timetable.DoesNotExist:
        return Response(
            {'error': f'Timetable entry with ID {entry_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error deleting timetable entry: {str(e)}')
        return Response(
            {'error': f'Failed to delete timetable entry: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
    
# Add these imports if not present
from dean_api.models import Announcement
from rest_framework import permissions

# Add these view functions to dean_api/views.py

@api_view(['GET'])
def get_current_dean_announcements(request):
    """Get announcements for current dean's faculty"""
    try:
        dean_id = request.GET.get('dean_id')
        
        if not dean_id:
            return Response(
                {'error': 'dean_id parameter is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        print(f"📢 Getting announcements for dean: {dean_id}")
        
        # Get the dean
        try:
            dean = Dean.objects.get(dean_id=dean_id)
        except Dean.DoesNotExist:
            return Response(
                {'error': f'Dean with ID {dean_id} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        faculty = dean.faculty
        print(f"✅ Dean found: {dean.full_name}, Faculty: {faculty.name}")
        
        # Get announcements for this faculty
        announcements = Announcement.objects.filter(
            faculty=faculty
        ).select_related('author').order_by('-date_posted')
        
        # Serialize data
        announcements_data = []
        for announcement in announcements:
            announcements_data.append({
                'id': announcement.id,
                'title': announcement.title,
                'message': announcement.message,
                'author': announcement.author.id if announcement.author else None,
                'author_name': announcement.author.get_full_name() if announcement.author else 'Unknown',
                'faculty': {
                    'id': announcement.faculty.id,
                    'name': announcement.faculty.name,
                    'code': announcement.faculty.code,
                },
                'date_posted': announcement.date_posted.isoformat(),
            })
        
        response_data = {
            'success': True,
            'faculty': {
                'id': faculty.id,
                'name': faculty.name,
                'code': faculty.code,
            },
            'announcements': announcements_data,
            'total': announcements.count(),
        }
        
        print(f"✅ Returning {announcements.count()} announcements")
        return Response(response_data)
        
    except Exception as e:
        print(f'❌ Error getting announcements: {str(e)}')
        return Response(
            {'error': f'Failed to load announcements: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
def create_announcement(request):
    """Create a new announcement"""
    try:
        print("📝 Creating new announcement...")
        data = request.data
        
        # Validate required fields
        required_fields = ['title', 'message', 'faculty_id', 'dean_id']
        for field in required_fields:
            if field not in data:
                return Response(
                    {'error': f'{field.replace("_", " ").title()} is required'},
                    status=status.HTTP_400_BAD_REQUEST
                )
        
        # Get faculty
        try:
            faculty = Faculty.objects.get(id=data['faculty_id'])
        except Faculty.DoesNotExist:
            return Response(
                {'error': f'Faculty with ID {data["faculty_id"]} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Get author (dean)
        try:
            dean = Dean.objects.get(dean_id=data['dean_id'])
        except Dean.DoesNotExist:
            return Response(
                {'error': f'Dean with ID {data["dean_id"]} not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Get user account for dean
        try:
            author = User.objects.get(dean_id=data['dean_id'])
        except User.DoesNotExist:
            # Try to find by email as fallback
            try:
                author = User.objects.get(email=dean.email)
            except User.DoesNotExist:
                return Response(
                    {'error': f'User account not found for dean {data["dean_id"]}'},
                    status=status.HTTP_404_NOT_FOUND
                )
        
        # Create the announcement
        announcement = Announcement.objects.create(
            title=data['title'],
            message=data['message'],
            author=author,
            faculty=faculty,
        )
        
        # Prepare response
        response_data = {
            'success': True,
            'message': 'Announcement created successfully',
            'announcement': {
                'id': announcement.id,
                'title': announcement.title,
                'message': announcement.message,
                'author': author.id,
                'author_name': author.get_full_name(),
                'faculty': {
                    'id': faculty.id,
                    'name': faculty.name,
                    'code': faculty.code,
                },
                'date_posted': announcement.date_posted.isoformat(),
            }
        }
        
        print(f"✅ Announcement created: {announcement.title}")
        return Response(response_data, status=status.HTTP_201_CREATED)
        
    except Exception as e:
        print(f'❌ Error creating announcement: {str(e)}')
        return Response(
            {'error': f'Failed to create announcement: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['DELETE'])
def delete_announcement(request, announcement_id):
    """Delete an announcement"""
    try:
        print(f"🗑️ Deleting announcement: {announcement_id}")
        
        # Check if announcement exists
        announcement = Announcement.objects.get(id=announcement_id)
        
        # Optional: Check if user has permission to delete
        # (You could add permission checks here)
        
        announcement.delete()
        
        return Response({
            'success': True,
            'message': 'Announcement deleted successfully',
        })
        
    except Announcement.DoesNotExist:
        return Response(
            {'error': f'Announcement with ID {announcement_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error deleting announcement: {str(e)}')
        return Response(
            {'error': f'Failed to delete announcement: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )