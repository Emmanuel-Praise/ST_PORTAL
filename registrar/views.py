# registrar/views.py - COMPLETE CORRECTED VERSION
from rest_framework import viewsets, status, permissions
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from django.shortcuts import get_object_or_404
from django.db import transaction
from django.core.mail import send_mail
from django.conf import settings
from .models import Student, Teacher, Dean
from .serializers import StudentSerializer, TeacherSerializer, DeanSerializer
from accounts.models import PreRegisteredID, User
from core.models import Faculty, Department
import random
import string

DEFAULT_PASSWORD = "Catuc@2026"

def create_student_user(student):
    """Helper function to create user for a student"""
    try:
        # Check if user already exists
        if User.objects.filter(matric=student.matricule).exists():
            print(f"⚠️ User already exists for student {student.matricule}")
            return None
        
        if User.objects.filter(email=student.email).exists():
            print(f"⚠️ Email already registered for student {student.matricule}")
            return None
        
        # Create user
        user = User.objects.create_user(
            username=student.matricule.lower(),
            email=student.email,
            password=DEFAULT_PASSWORD,
            first_name=student.first_name,
            last_name=student.last_name,
            role='student',
            matric=student.matricule,
            phone=student.phone,
            status='ACTIVE',
            is_active=True
        )
        
        print(f"✅ Created User for student {student.matricule}")
        
        # Link user to student
        student.user_account = user
        student.save()
        
        return user
    except Exception as e:
        print(f"❌ Error creating user for student {student.matricule}: {e}")
        return None

def create_teacher_user(teacher):
    """Helper function to create user for a teacher"""
    try:
        # Check if user already exists
        if User.objects.filter(staff_id=teacher.teacher_id).exists():
            print(f"⚠️ User already exists for teacher {teacher.teacher_id}")
            return None
        
        if User.objects.filter(email=teacher.email).exists():
            print(f"⚠️ Email already registered for teacher {teacher.teacher_id}")
            return None
        
        # Create user
        user = User.objects.create_user(
            username=teacher.teacher_id.lower(),
            email=teacher.email,
            password=DEFAULT_PASSWORD,
            first_name=teacher.first_name,
            last_name=teacher.last_name,
            role='teacher',
            staff_id=teacher.teacher_id,
            phone=teacher.phone,
            status='ACTIVE',
            is_active=True
        )
        
        print(f"✅ Created User for teacher {teacher.teacher_id}")
        
        # Link user to teacher
        teacher.user_account = user
        teacher.save()
        
        return user
    except Exception as e:
        print(f"❌ Error creating user for teacher {teacher.teacher_id}: {e}")
        return None

def create_dean_user(dean):
    """Helper function to create user for a dean"""
    try:
        # Check if user already exists
        if User.objects.filter(dean_id=dean.dean_id).exists():
            print(f"⚠️ User already exists for dean {dean.dean_id}")
            return None
        
        if User.objects.filter(email=dean.email).exists():
            print(f"⚠️ Email already registered for dean {dean.dean_id}")
            return None
        
        # Create user
        user = User.objects.create_user(
            username=dean.dean_id.lower(),
            email=dean.email,
            password=DEFAULT_PASSWORD,
            first_name=dean.first_name,
            last_name=dean.last_name,
            role='dean',
            dean_id=dean.dean_id,
            phone=dean.phone,
            status='ACTIVE',
            is_active=True
        )
        
        print(f"✅ Created User for dean {dean.dean_id}")
        
        # Link user to dean
        dean.user_account = user
        dean.save()
        
        return user
    except Exception as e:
        print(f"❌ Error creating user for dean {dean.dean_id}: {e}")
        return None

def is_registrar_user(request):
    """Check if the request is from a registrar user"""
    is_registrar = False
    
    # Check if user is authenticated
    if request.user and request.user.is_authenticated:
        try:
            # Try to get user from database
            try:
                user_obj = User.objects.get(username=request.user.username)
                if user_obj.role == 'registrar':
                    is_registrar = True
                    print(f"✅ Registrar user detected: {user_obj.username}")
            except User.DoesNotExist:
                print(f"⚠️ User not found in database")
        except Exception as e:
            print(f"⚠️ Error checking user role: {e}")
    
    # DEVELOPMENT MODE: Always allow registrar for testing
    # Set to False in production
    DEVELOPMENT_MODE = True
    if DEVELOPMENT_MODE:
        print(f"🔧 DEVELOPMENT MODE: Treating all requests as from registrar")
        return True
    
    return is_registrar

class StudentViewSet(viewsets.ModelViewSet):
    queryset = Student.objects.all().order_by('-created_at')
    serializer_class = StudentSerializer
    permission_classes = [permissions.AllowAny]  # Changed to AllowAny
    
    def create(self, request, *args, **kwargs):
        try:
            print(f"📥 CREATE STUDENT REQUEST RECEIVED")
            print(f"   Data received: {request.data}")
            
            serializer = self.get_serializer(data=request.data)
            
            if not serializer.is_valid():
                print(f"❌ Serializer validation errors: {serializer.errors}")
                return Response(
                    {'error': serializer.errors},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            print(f"✅ Serializer is valid")
            serializer.is_valid(raise_exception=True)
            
            # Check if matricule already exists
            matricule = serializer.validated_data.get('matricule')
            print(f"   Matricule: {matricule}")
            
            if Student.objects.filter(matricule=matricule).exists():
                print(f"❌ Matricule already exists: {matricule}")
                return Response(
                    {'error': 'Student with this matricule already exists'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            print(f"✅ Matricule is unique")
            
            # Check if request is from registrar
            is_registrar = is_registrar_user(request)
            print(f"   Is registrar: {is_registrar}")
            
            # If not registrar, check pre-registration
            if not is_registrar:
                print(f"   Checking pre-registration for matricule: {matricule}")
                pre_reg = PreRegisteredID.objects.filter(
                    role='student', 
                    role_id=matricule,
                    is_used=False
                ).first()
                
                if not pre_reg:
                    # Also check the new PreRegisteredMatricule model
                    from accounts.models import PreRegisteredMatricule
                    pre_reg_mat = PreRegisteredMatricule.objects.filter(
                        matricule=matricule,
                        is_used=False
                    ).first()
                    
                    if not pre_reg_mat:
                        return Response(
                            {'error': 'Student ID not pre-registered'},
                            status=status.HTTP_400_BAD_REQUEST
                        )
            else:
                print(f"✅ Bypassing pre-registration check (registrar mode)")
            
            # Create student
            print(f"   Creating student record...")
            with transaction.atomic():
                student = serializer.save()
                print(f"✅ Student record created: {student.id} - {student.matricule}")
                
                # Mark pre-registered as used if applicable
                if not is_registrar:
                    # Mark in PreRegisteredID
                    pre_reg_id = PreRegisteredID.objects.filter(
                        role='student', 
                        role_id=matricule,
                        is_used=False
                    ).first()
                    if pre_reg_id:
                        pre_reg_id.is_used = True
                        pre_reg_id.save()
                        print(f"✅ Marked PreRegisteredID as used")
                    
                    # Also mark in PreRegisteredMatricule
                    from accounts.models import PreRegisteredMatricule
                    pre_reg_mat = PreRegisteredMatricule.objects.filter(
                        matricule=matricule,
                        is_used=False
                    ).first()
                    if pre_reg_mat:
                        pre_reg_mat.is_used = True
                        pre_reg_mat.save()
                        print(f"✅ Marked PreRegisteredMatricule as used")
                
                # Create user account
                print(f"   Creating user account...")
                try:
                    user = create_student_user(student)
                    if user:
                        print(f"✅ User account created: {user.username}")
                    else:
                        print(f"⚠️ User account not created (create_student_user returned None)")
                except Exception as e:
                    print(f"❌ Error creating user account: {str(e)}")
                    # Don't fail for registrar users
                    if not is_registrar:
                        transaction.set_rollback(True)
                        return Response(
                            {'error': f'Failed to create user account: {str(e)}'},
                            status=status.HTTP_400_BAD_REQUEST
                        )
                    else:
                        print(f"ℹ️ Student created without user (registrar mode - continuing)")
            
            print(f"🎉 Student creation completed successfully")
            
            headers = self.get_success_headers(serializer.data)
            return Response(
                serializer.data, 
                status=status.HTTP_201_CREATED, 
                headers=headers
            )
            
        except Exception as e:
            print(f"💥 UNEXPECTED ERROR in create student: {str(e)}")
            import traceback
            traceback.print_exc()
            return Response(
                {'error': str(e)}, 
                status=status.HTTP_400_BAD_REQUEST
            )
    
    def update(self, request, *args, **kwargs):
        try:
            instance = self.get_object()
            serializer = self.get_serializer(instance, data=request.data, partial=True)
            serializer.is_valid(raise_exception=True)
            
            # Don't allow changing matricule
            if 'matricule' in request.data and request.data['matricule'] != instance.matricule:
                return Response(
                    {'error': 'Cannot change matricule'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            self.perform_update(serializer)
            return Response(serializer.data)
            
        except Exception as e:
            return Response(
                {'error': str(e)}, 
                status=status.HTTP_400_BAD_REQUEST
            )
    
    @action(detail=False, methods=['post'])
    def bulk_level_update(self, request):
        try:
            student_ids = request.data.get('student_ids', [])
            from_level = request.data.get('from_level')
            to_level = request.data.get('to_level')
            
            if not student_ids or not from_level or not to_level:
                return Response(
                    {'error': 'Missing required parameters'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # Update students
            updated_count = Student.objects.filter(
                id__in=student_ids, 
                level=from_level
            ).update(level=to_level)
            
            return Response({
                'success': True,
                'message': f'Updated {updated_count} students from {from_level} to {to_level}',
                'updated_count': updated_count
            })
            
        except Exception as e:
            return Response(
                {'error': str(e)}, 
                status=status.HTTP_400_BAD_REQUEST
            )

class TeacherViewSet(viewsets.ModelViewSet):
    queryset = Teacher.objects.all().order_by('-created_at')
    serializer_class = TeacherSerializer
    permission_classes = [permissions.AllowAny]
    
    def create(self, request, *args, **kwargs):
        try:
            print(f"📥 CREATE TEACHER REQUEST RECEIVED")
            print(f"   Data received: {request.data}")
            
            serializer = self.get_serializer(data=request.data)
            
            if not serializer.is_valid():
                print(f"❌ Serializer validation errors: {serializer.errors}")
                return Response(
                    {'error': serializer.errors},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            print(f"✅ Serializer is valid")
            serializer.is_valid(raise_exception=True)
            
            # Check if teacher_id already exists
            teacher_id = serializer.validated_data.get('teacher_id')
            print(f"   Teacher ID: {teacher_id}")
            
            if Teacher.objects.filter(teacher_id=teacher_id).exists():
                print(f"❌ Teacher ID already exists: {teacher_id}")
                return Response(
                    {'error': 'Teacher with this ID already exists'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            print(f"✅ Teacher ID is unique")
            
            # Check if request is from registrar
            is_registrar = is_registrar_user(request)
            print(f"   Is registrar: {is_registrar}")
            
            # If not registrar, check pre-registration
            if not is_registrar:
                print(f"   Checking pre-registration for teacher ID: {teacher_id}")
                pre_reg = PreRegisteredID.objects.filter(
                    role='teacher', 
                    role_id=teacher_id,
                    is_used=False
                ).first()
                
                if not pre_reg:
                    return Response(
                        {'error': 'Teacher ID not pre-registered'},
                        status=status.HTTP_400_BAD_REQUEST
                    )
            else:
                print(f"✅ Bypassing pre-registration check (registrar mode)")
            
            # Create teacher
            print(f"   Creating teacher record...")
            with transaction.atomic():
                teacher = serializer.save()
                print(f"✅ Teacher record created: {teacher.id} - {teacher.teacher_id}")
                
                # Mark pre-registered as used if applicable
                if not is_registrar and pre_reg:
                    pre_reg.is_used = True
                    pre_reg.save()
                    print(f"✅ Pre-registration marked as used")
                
                # Create user account
                print(f"   Creating user account...")
                try:
                    user = create_teacher_user(teacher)
                    if user:
                        print(f"✅ User account created: {user.username}")
                    else:
                        print(f"⚠️ User account not created (create_teacher_user returned None)")
                except Exception as e:
                    print(f"❌ Error creating user account: {str(e)}")
                    # Don't fail for registrar users
                    if not is_registrar:
                        transaction.set_rollback(True)
                        return Response(
                            {'error': f'Failed to create user account: {str(e)}'},
                            status=status.HTTP_400_BAD_REQUEST
                        )
                    else:
                        print(f"ℹ️ Teacher created without user (registrar mode - continuing)")
            
            print(f"🎉 Teacher creation completed successfully")
            
            headers = self.get_success_headers(serializer.data)
            return Response(
                serializer.data, 
                status=status.HTTP_201_CREATED, 
                headers=headers
            )
            
        except Exception as e:
            print(f"💥 UNEXPECTED ERROR in create teacher: {str(e)}")
            import traceback
            traceback.print_exc()
            return Response(
                {'error': str(e)}, 
                status=status.HTTP_400_BAD_REQUEST
            )
    
    def update(self, request, *args, **kwargs):
        try:
            instance = self.get_object()
            serializer = self.get_serializer(instance, data=request.data, partial=True)
            serializer.is_valid(raise_exception=True)
            
            # Don't allow changing teacher_id
            if 'teacher_id' in request.data and request.data['teacher_id'] != instance.teacher_id:
                return Response(
                    {'error': 'Cannot change teacher ID'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            self.perform_update(serializer)
            return Response(serializer.data)
            
        except Exception as e:
            return Response(
                {'error': str(e)}, 
                status=status.HTTP_400_BAD_REQUEST
            )

class DeanViewSet(viewsets.ModelViewSet):
    queryset = Dean.objects.all().order_by('-created_at')
    serializer_class = DeanSerializer
    permission_classes = [permissions.AllowAny]
    
    # In registrar/views.py - UPDATE THE DEANVIEWSET CREATE METHOD

    def create(self, request, *args, **kwargs):
        try:
            print(f"📥 CREATE DEAN REQUEST RECEIVED")
            print(f"   Data received: {request.data}")
            print(f"   Data type: {type(request.data)}")
            
            # Check if data is a dictionary
            if not isinstance(request.data, dict):
                print(f"❌ Request data is not a dictionary")
                return Response(
                    {'error': 'Invalid data format'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # Validate required fields
            required_fields = ['dean_id', 'first_name', 'last_name', 'email', 'phone', 'faculty']
            for field in required_fields:
                if field not in request.data:
                    print(f"❌ Missing required field: {field}")
                    return Response(
                        {'error': f'{field} is required'},
                        status=status.HTTP_400_BAD_REQUEST
                    )
            
            print(f"✅ All required fields present")
            
            serializer = self.get_serializer(data=request.data)
            
            if not serializer.is_valid():
                print(f"❌ Serializer validation errors: {serializer.errors}")
                return Response(
                    {'error': serializer.errors},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            print(f"✅ Serializer is valid")
            serializer.is_valid(raise_exception=True)
            
            # Check if dean_id already exists
            dean_id = serializer.validated_data.get('dean_id')
            print(f"   Dean ID: {dean_id}")
            
            if Dean.objects.filter(dean_id=dean_id).exists():
                print(f"❌ Dean ID already exists: {dean_id}")
                return Response(
                    {'error': 'Dean with this ID already exists'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            print(f"✅ Dean ID is unique")
            
            # Check if faculty already has a dean
            faculty = serializer.validated_data.get('faculty')
            print(f"   Faculty object: {faculty}")
            print(f"   Faculty ID: {faculty.id if faculty else 'None'}")
            print(f"   Faculty name: {faculty.name if faculty else 'None'}")
            
            if Dean.objects.filter(faculty=faculty).exists():
                print(f"❌ Faculty already has a dean: {faculty.name}")
                return Response(
                    {'error': 'This faculty already has a dean'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            print(f"✅ Faculty does not have a dean yet")
            
            # Check if request is from registrar
            is_registrar = is_registrar_user(request)
            print(f"   Is registrar: {is_registrar}")
            
            # If not registrar, check pre-registration
            if not is_registrar:
                print(f"   Checking pre-registration for dean ID: {dean_id}")
                pre_reg = PreRegisteredID.objects.filter(
                    role='dean', 
                    role_id=dean_id,
                    is_used=False
                ).first()
                
                if not pre_reg:
                    return Response(
                        {'error': 'Dean ID not pre-registered'},
                        status=status.HTTP_400_BAD_REQUEST
                    )
            else:
                print(f"✅ Bypassing pre-registration check (registrar mode)")
            
            # Create dean
            print(f"   Creating dean record...")
            with transaction.atomic():
                try:
                    dean = serializer.save()
                    print(f"✅ Dean record created: {dean.id} - {dean.dean_id}")
                    print(f"✅ Dean faculty: {dean.faculty.name if dean.faculty else 'None'}")
                    
                    # Mark pre-registered as used if applicable
                    if not is_registrar and pre_reg:
                        pre_reg.is_used = True
                        pre_reg.save()
                        print(f"✅ Pre-registration marked as used")
                    
                    # Update faculty dean name (if faculty model has dean_name field)
                    if hasattr(faculty, 'dean_name'):
                        faculty.dean_name = f"{dean.title} {dean.first_name} {dean.last_name}"
                        faculty.save()
                        print(f"✅ Updated faculty dean name: {faculty.dean_name}")
                    else:
                        print(f"ℹ️ Faculty model doesn't have dean_name field")
                    
                    # Create user account
                    print(f"   Creating user account...")
                    try:
                        user = create_dean_user(dean)
                        if user:
                            print(f"✅ User account created: {user.username}")
                        else:
                            print(f"⚠️ User account not created (create_dean_user returned None)")
                    except Exception as e:
                        print(f"❌ Error creating user account: {str(e)}")
                        # Don't fail for registrar users
                        if not is_registrar:
                            transaction.set_rollback(True)
                            return Response(
                                {'error': f'Failed to create user account: {str(e)}'},
                                status=status.HTTP_400_BAD_REQUEST
                            )
                        else:
                            print(f"ℹ️ Dean created without user (registrar mode - continuing)")
                    
                    print(f"🎉 Dean creation completed successfully")
                    
                    # Return the created dean data
                    response_serializer = self.get_serializer(dean)
                    return Response(
                        response_serializer.data, 
                        status=status.HTTP_201_CREATED
                    )
                    
                except Exception as e:
                    print(f"💥 ERROR saving dean: {str(e)}")
                    import traceback
                    traceback.print_exc()
                    return Response(
                        {'error': f'Failed to create dean: {str(e)}'},
                        status=status.HTTP_400_BAD_REQUEST
                    )
                
        except Exception as e:
            print(f"💥 UNEXPECTED ERROR in create dean: {str(e)}")
            import traceback
            traceback.print_exc()
            return Response(
                {'error': str(e)}, 
                status=status.HTTP_400_BAD_REQUEST
            )


    def update(self, request, *args, **kwargs):
        try:
            instance = self.get_object()
            serializer = self.get_serializer(instance, data=request.data, partial=True)
            serializer.is_valid(raise_exception=True)
            
            # Don't allow changing dean_id
            if 'dean_id' in request.data and request.data['dean_id'] != instance.dean_id:
                return Response(
                    {'error': 'Cannot change dean ID'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            self.perform_update(serializer)
            return Response(serializer.data)
            
        except Exception as e:
            return Response(
                {'error': str(e)}, 
                status=status.HTTP_400_BAD_REQUEST
            )

# This is the standalone view for bulk level update
def bulk_level_update(request):
    viewset = StudentViewSet()
    viewset.request = request
    viewset.format_kwarg = None
    return viewset.bulk_level_update(request)