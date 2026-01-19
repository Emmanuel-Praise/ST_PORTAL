# profiles/views.py - UPDATED WITH SYNC
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response

from registrar.models import Teacher, Course
from dean_api.models import Timetable
from .models import TeacherProfile

@api_view(['GET'])
def get_teacher_profile(request, teacher_id):
    """Get teacher's profile information"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        profile, created = TeacherProfile.objects.get_or_create(teacher=teacher)
        
        # Get teacher courses
        courses = Course.objects.filter(teacher=teacher)
        course_list = []
        for course in courses:
            course_list.append({
                'id': course.id,
                'code': course.code,
                'name': course.name,
                'credits': course.credits,
                'level': course.level,
                'semester': course.semester,
                'faculty': course.faculty.name if course.faculty else None,
            })
        
        return Response({
            'success': True,
            'teacher': {
                'teacher_id': teacher.teacher_id,
                'first_name': teacher.first_name,
                'last_name': teacher.last_name,
                'title': teacher.title,
                'email': teacher.email,
                'phone': str(teacher.phone),
                'faculty': teacher.faculty.name if teacher.faculty else None,
                'full_name': teacher.full_name,
            },
            'profile': {
                'bio': profile.bio or '',
                'office_hours': profile.office_hours or '',
                'profile_photo': profile.profile_photo.url if profile.profile_photo else None,
                'qualifications': profile.qualifications or '',
                'research_interests': profile.research_interests or '',
            },
            'courses': course_list,
            'course_count': len(course_list),
        })
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error getting teacher profile: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['POST'])
def update_teacher_profile(request, teacher_id):
    """Update teacher's profile WITH SYNC"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        profile, created = TeacherProfile.objects.get_or_create(teacher=teacher)
        
        data = request.data
        print(f"📝 Updating profile for {teacher_id}: {data}")
        
        # Collect teacher data to sync
        teacher_data = {}
        
        # Update profile fields first
        if 'bio' in data:
            profile.bio = data['bio'] or ''
        if 'office_hours' in data:
            profile.office_hours = data['office_hours'] or ''
        if 'qualifications' in data:
            profile.qualifications = data['qualifications'] or ''
        if 'research_interests' in data:
            profile.research_interests = data['research_interests'] or ''
        
        profile.save()
        
        # Collect teacher data for sync
        if 'first_name' in data:
            teacher_data['first_name'] = data['first_name']
        if 'last_name' in data:
            teacher_data['last_name'] = data['last_name']
        if 'email' in data:
            teacher_data['email'] = data['email']
        if 'phone' in data:
            teacher_data['phone'] = data['phone']
        
        # Sync to Teacher and User models
        if teacher_data:
            profile.sync_to_teacher(teacher_data)
        
        return Response({
            'success': True,
            'message': 'Profile updated successfully',
            'teacher': {
                'teacher_id': teacher.teacher_id,
                'first_name': teacher.first_name,
                'last_name': teacher.last_name,
                'title': teacher.title,
                'email': teacher.email,
                'phone': str(teacher.phone),
                'faculty': teacher.faculty.name if teacher.faculty else None,
                'full_name': teacher.full_name,
            },
            'profile': {
                'bio': profile.bio or '',
                'office_hours': profile.office_hours or '',
                'profile_photo': profile.profile_photo.url if profile.profile_photo else None,
                'qualifications': profile.qualifications or '',
                'research_interests': profile.research_interests or '',
            }
        })
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error updating teacher profile: {e}')
        return Response({'error': str(e)}, status=500)

@api_view(['POST'])
def upload_profile_photo(request, teacher_id):
    """Upload profile photo WITH SYNC"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        profile, created = TeacherProfile.objects.get_or_create(teacher=teacher)
        
        if 'profile_photo' not in request.FILES:
            return Response(
                {'error': 'No profile photo provided'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Save photo - sync happens automatically in save() method
        profile.profile_photo = request.FILES['profile_photo']
        profile.save()  # This will trigger sync_to_teacher
        
        print(f"✅ Photo uploaded and synced for {teacher_id}")
        
        return Response({
            'success': True,
            'message': 'Profile photo uploaded successfully',
            'profile_photo_url': profile.profile_photo.url if profile.profile_photo else None
        })
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error uploading profile photo: {e}')
        return Response({'error': str(e)}, status=500)

# ... keep the other views (get_teacher_courses, get_teacher_schedule, etc.) the same ...
@api_view(['POST'])
def upload_profile_photo(request, teacher_id):
    """Upload profile photo - SIMPLE VERSION"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        profile, created = TeacherProfile.objects.get_or_create(teacher=teacher)
        
        # Check if photo is provided
        if 'profile_photo' not in request.FILES:
            return Response(
                {'error': 'No profile photo provided'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Save photo
        profile.profile_photo = request.FILES['profile_photo']
        profile.save()
        
        # Update user if exists (FIXED: Check if exists)
        try:
            if hasattr(teacher, 'user_account') and teacher.user_account:
                teacher.user_account.profile_picture = profile.profile_photo
                teacher.user_account.save()
        except Exception as e:
            print(f"Note: Could not update user profile picture: {e}")
        
        return Response({
            'success': True,
            'message': 'Profile photo uploaded successfully',
            'profile_photo_url': profile.profile_photo.url if profile.profile_photo else None
        })
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error uploading profile photo: {e}')
        return Response({'error': str(e)}, status=500)



@api_view(['GET'])
def get_teacher_courses(request, teacher_id):
    """Get teacher's courses - SIMPLE VERSION"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        courses = Course.objects.filter(teacher=teacher)
        
        course_list = []
        for course in courses:
            course_list.append({
                'id': course.id,
                'code': course.code,
                'name': course.name,
                'credits': course.credits,
                'level': course.level,
                'semester': course.semester,
                'faculty': course.faculty.name if course.faculty else None,
                'hours': course.hours,
            })
        
        return Response({
            'success': True,
            'teacher_id': teacher_id,
            'teacher_name': teacher.full_name,
            'courses': course_list,
            'count': len(course_list)
        })
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error getting teacher courses: {e}')
        return Response({'error': str(e)}, status=500)

@api_view(['GET'])
def get_teacher_schedule(request, teacher_id):
    """Get teacher's complete weekly schedule - SIMPLE VERSION"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Get teacher's courses
        teacher_courses = Course.objects.filter(teacher=teacher)
        course_ids = teacher_courses.values_list('id', flat=True)
        
        if not course_ids:
            return Response({
                'success': True,
                'teacher_id': teacher_id,
                'teacher_name': teacher.full_name,
                'weekly_schedule': {},
                'message': 'No courses assigned'
            })
        
        # Get ALL timetable entries for teacher's courses
        timetable_slots = Timetable.objects.filter(courses__id__in=course_ids).distinct()
        
        # Organize by day
        weekly_schedule = {}
        days_order = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday']
        
        for day in days_order:
            weekly_schedule[day] = []
        
        for slot in timetable_slots:
            # Get courses for this teacher in this slot
            teacher_courses_in_slot = slot.courses.filter(teacher=teacher)
            
            for course in teacher_courses_in_slot:
                weekly_schedule[slot.day].append({
                    'id': slot.id,
                    'time_slot': slot.time_slot,
                    'hall': slot.hall,
                    'course': {
                        'id': course.id,
                        'code': course.code,
                        'name': course.name,
                        'credits': course.credits,
                        'level': course.level,
                    },
                    'faculty': slot.faculty.name if slot.faculty else None,
                })
        
        # Sort each day by time
        time_order = {'08:00-10:00': 1, '10:00-12:00': 2, '13:00-15:00': 3, '15:00-17:00': 4}
        
        for day in weekly_schedule:
            weekly_schedule[day].sort(key=lambda x: time_order.get(x['time_slot'], 99))
        
        # Calculate stats
        total_classes = sum(len(classes) for classes in weekly_schedule.values())
        
        return Response({
            'success': True,
            'teacher_id': teacher_id,
            'teacher_name': teacher.full_name,
            'weekly_schedule': weekly_schedule,
            'stats': {
                'total_classes': total_classes,
                'days_with_classes': sum(1 for day in weekly_schedule if weekly_schedule[day]),
            }
        })
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error getting teacher schedule: {e}')
        return Response({'error': str(e)}, status=500)

@api_view(['GET'])
def get_teacher_schedule_by_day(request, teacher_id, day):
    """Get teacher's schedule for a specific day"""
    try:
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Get teacher's courses
        teacher_courses = Course.objects.filter(teacher=teacher)
        course_ids = teacher_courses.values_list('id', flat=True)
        
        if not course_ids:
            return Response({
                'success': True,
                'teacher_id': teacher_id,
                'teacher_name': teacher.full_name,
                'day': day,
                'schedule': [],
                'count': 0,
                'message': 'No courses assigned'
            })
        
        # Get timetable entries for specific day
        timetable_slots = Timetable.objects.filter(day=day, courses__id__in=course_ids).distinct()
        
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
                        'credits': course.credits,
                        'level': course.level,
                    },
                })
        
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
        print(f'❌ Error getting teacher schedule: {e}')
        return Response({'error': str(e)}, status=500)

@api_view(['GET'])
def test_profiles_api(request):
    """Test endpoint"""
    return Response({
        'success': True,
        'message': 'Profiles API is working',
        'endpoints': [
            'GET /api/profiles/teacher/<teacher_id>/profile/',
            'POST /api/profiles/teacher/<teacher_id>/update/',
            'POST /api/profiles/teacher/<teacher_id>/photo/',
            'GET /api/profiles/teacher/<teacher_id>/courses/',
            'GET /api/profiles/teacher/<teacher_id>/schedule/',
            'GET /api/profiles/teacher/<teacher_id>/schedule/<day>/',
        ]
    })




# profiles/views.py - ADD TO EXISTING FILE
from .models import StudentProfile
from django.contrib.auth import update_session_auth_hash
from django.contrib.auth.hashers import check_password

# profiles/views.py - UPDATE GET PROFILE VIEW
@api_view(['GET'])
def get_student_profile(request, matricule):
    """Get student's profile information WITH PHOTO URL"""
    try:
        from registrar.models import Student
        student = Student.objects.get(matricule=matricule)
        profile, created = StudentProfile.objects.get_or_create(student=student)
        
        # Get photo URL
        photo_url = None
        if profile.profile_photo:
            photo_url = request.build_absolute_uri(profile.profile_photo.url)
        
        return Response({
            'success': True,
            'profile': {
                'matricule': student.matricule,
                'first_name': student.first_name,
                'last_name': student.last_name,
                'full_name': student.full_name,
                'email': student.email,
                'phone': str(student.phone) if student.phone else None,
                'address': student.address or '',
                'faculty': student.faculty.name if student.faculty else None,
                'department': student.department.name if student.department else None,
                'level': student.level,
                'nickname': profile.nickname or '',
                'display_name': profile.display_name,
                'bio': profile.bio or '',
                'profile_photo_url': photo_url,  # MAKE SURE THIS IS INCLUDED
                'show_nickname_to_classmates': profile.show_nickname_to_classmates,
                'show_email_to_classmates': profile.show_email_to_classmates,
                'show_phone_to_classmates': profile.show_phone_to_classmates,
            }
        })
        
    except Student.DoesNotExist:
        return Response(
            {'error': f'Student with matricule {matricule} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error getting student profile: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


# profiles/views.py - FIXED UPDATE METHOD
@api_view(['POST'])
def update_student_profile(request, matricule):
    """Update student's profile - FIXED VERSION"""
    try:
        from registrar.models import Student
        student = Student.objects.get(matricule=matricule)
        profile, created = StudentProfile.objects.get_or_create(student=student)
        
        data = request.data
        print(f"📝 Updating profile for {matricule}: {data}")
        
        # Update Student model fields
        if 'email' in data and data['email']:
            student.email = data['email']
        if 'phone' in data and data['phone']:
            student.phone = data['phone']
        if 'address' in data:
            student.address = data['address'] or ''
        
        # Save student
        student.save()
        
        # Update User model if exists
        if student.user_account:
            user = student.user_account
            if 'email' in data and data['email']:
                user.email = data['email']
            if 'phone' in data and data['phone']:
                user.phone = data['phone']
            user.save()
        
        # Update StudentProfile fields
        if 'nickname' in data:
            profile.nickname = data['nickname'] or None
        if 'bio' in data:
            profile.bio = data['bio'] or ''
        if 'show_nickname_to_classmates' in data:
            profile.show_nickname_to_classmates = data['show_nickname_to_classmates']
        if 'show_email_to_classmates' in data:
            profile.show_email_to_classmates = data['show_email_to_classmates']
        if 'show_phone_to_classmates' in data:
            profile.show_phone_to_classmates = data['show_phone_to_classmates']
        
        profile.save()
        
        # Prepare response data
        response_data = {
            'success': True,
            'message': 'Profile updated successfully',
            'profile': {
                'matricule': student.matricule,
                'first_name': student.first_name,
                'last_name': student.last_name,
                'full_name': student.full_name,
                'email': student.email,
                'phone': str(student.phone) if student.phone else None,
                'address': student.address or '',
                'faculty': student.faculty.name if student.faculty else None,
                'department': student.department.name if student.department else None,
                'level': student.level,
                'nickname': profile.nickname or '',
                'display_name': profile.display_name,
                'bio': profile.bio or '',
                'profile_photo_url': request.build_absolute_uri(profile.profile_photo.url) if profile.profile_photo else None, 
                'show_nickname_to_classmates': profile.show_nickname_to_classmates,
                'show_email_to_classmates': profile.show_email_to_classmates,
                'show_phone_to_classmates': profile.show_phone_to_classmates,
            }
        }
        
        return Response(response_data)
        
    except Student.DoesNotExist:
        return Response(
            {'error': f'Student with matricule {matricule} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error updating student profile: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

# profiles/views.py - ADD THIS VIEW
@api_view(['GET'])
def check_student_photo(request, matricule):
    """Check if student photo exists"""
    try:
        from registrar.models import Student
        import os
        
        student = Student.objects.get(matricule=matricule)
        profile, created = StudentProfile.objects.get_or_create(student=student)
        
        photo_exists = False
        photo_path = None
        photo_url = None
        
        if profile.profile_photo:
            photo_path = profile.profile_photo.path
            photo_exists = os.path.exists(photo_path)
            photo_url = request.build_absolute_uri(profile.profile_photo.url) if photo_exists else None
        
        return Response({
            'success': True,
            'photo_exists': photo_exists,
            'photo_path': photo_path,
            'photo_url': photo_url,
            'profile_photo_name': profile.profile_photo.name if profile.profile_photo else None,
            'profile_photo_url_in_db': profile.profile_photo.url if profile.profile_photo else None,
        })
        
    except Exception as e:
        return Response({'error': str(e)}, status=500)

# profiles/views.py - SIMPLE PHOTO UPLOAD
from django.core.files.base import ContentFile
import base64

# profiles/views.py - UPDATED PHOTO UPLOAD
@api_view(['POST'])
def upload_student_profile_photo(request, matricule):
    """Upload student profile photo"""
    try:
        from registrar.models import Student
        student = Student.objects.get(matricule=matricule)
        profile, created = StudentProfile.objects.get_or_create(student=student)
        
        if 'profile_photo' not in request.FILES:
            return Response(
                {'error': 'No profile photo provided'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Save the photo
        profile.profile_photo = request.FILES['profile_photo']
        profile.save()  # This will automatically sync to User model
        
        print(f"✅ Photo saved for {matricule}")
        
        # Return the photo URL
        photo_url = None
        if profile.profile_photo:
            photo_url = request.build_absolute_uri(profile.profile_photo.url)
        
        return Response({
            'success': True,
            'message': 'Profile photo uploaded successfully',
            'profile_photo_url': photo_url,
        })
        
    except Student.DoesNotExist:
        return Response(
            {'error': f'Student with matricule {matricule} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error uploading profile photo: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['POST'])
def change_student_password(request, matricule):
    """Change student account password"""
    try:
        from registrar.models import Student
        student = Student.objects.get(matricule=matricule)
        
        # Check if student has a user account
        if not student.user_account:
            return Response(
                {'error': 'No user account linked to this student'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        user = student.user_account
        
        # Validate current password
        current_password = request.data.get('current_password')
        if not check_password(current_password, user.password):
            return Response(
                {'error': 'Current password is incorrect'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Validate new password
        new_password = request.data.get('new_password')
        confirm_password = request.data.get('confirm_password')
        
        if not new_password or len(new_password) < 8:
            return Response(
                {'error': 'New password must be at least 8 characters'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        if new_password != confirm_password:
            return Response(
                {'error': 'New passwords do not match'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Update password
        user.set_password(new_password)
        user.save()
        
        # Update session auth hash if user is logged in
        if request.user == user:
            update_session_auth_hash(request, user)
        
        return Response({
            'success': True,
            'message': 'Password changed successfully'
        })
        
    except Student.DoesNotExist:
        return Response(
            {'error': f'Student with matricule {matricule} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error changing password: {e}')
        return Response({'error': str(e)}, status=500)
    


# profiles/views.py - EMERGENCY FIX
@api_view(['POST'])
def save_student_photo(request, matricule):
    """Emergency photo save - just save it"""
    try:
        from registrar.models import Student
        
        # Get student
        student = Student.objects.get(matricule=matricule)
        
        # Create or get profile
        profile, created = StudentProfile.objects.get_or_create(student=student)
        
        # Get the file
        file = request.FILES.get('profile_photo')
        if not file:
            return Response({'error': 'No file'}, status=400)
        
        # Save it
        profile.profile_photo.save(file.name, file)
        profile.save()
        
        # Return success
        return Response({
            'success': True,
            'message': 'Photo saved',
            'url': profile.profile_photo.url,
        })
        
    except Exception as e:
        return Response({'error': str(e)}, status=500)