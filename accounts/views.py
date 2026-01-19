# accounts/views.py - COMPLETELY CORRECTED VERSION
from rest_framework import viewsets, status, permissions, generics
from rest_framework.decorators import api_view, action, permission_classes
from rest_framework.response import Response
from rest_framework.authtoken.models import Token
from rest_framework.authtoken.views import ObtainAuthToken
from rest_framework.permissions import IsAuthenticated, AllowAny
from django.contrib.auth import authenticate
from django.shortcuts import get_object_or_404
from django.db import transaction
from django.core.mail import send_mail
from django.conf import settings
from django.utils import timezone
from .models import User, PreRegisteredID, PreRegisteredMatricule, StudentRegistrationRequest
from registrar.models import Student, Teacher, Dean
from core.models import Faculty, Department
from .serializers import (
    UserLoginSerializer, UserSerializer, StudentSerializer,
    TeacherSerializer, DeanSerializer, FacultySerializer,
    DepartmentSerializer
)
import random
import string
import logging
from datetime import datetime
import os

logger = logging.getLogger(__name__)

# ========== EMAIL HELPER FUNCTIONS (MOVE TO TOP) ==========

def send_registration_email(email, matricule, password, auto_approved=True):
    """
    Send registration email with credentials to student
    Returns: (success: bool)
    """
    try:
        if auto_approved:
            subject = f'CATUC Portal Registration Complete - {matricule}'
            approval_note = 'Your registration was automatically approved.'
        else:
            subject = f'CATUC Portal Registration Approved - {matricule}'
            approval_note = 'Your registration has been approved by administration.'
        
        # Simple email
        message = f"""
CATUC UNIVERSITY - STUDENT PORTAL

Dear Student,

{approval_note}

Your login credentials:
Matricule: {matricule}
Password: {password}

Catuc 
City Of Wisdom 
Wisdom City

IMPORTANT:
1. Keep your password secure
2. Change password after first login
3. Contact admin for issues

Best regards,
CATUC University Administration
"""
        
        send_mail(
            subject=subject,
            message=message,
            from_email=settings.DEFAULT_FROM_EMAIL,
            recipient_list=[email],
            fail_silently=False,
        )
        
        # print(f"\n✅ Email sent to: {email}")
        # print(f"   Matricule: {matricule}")
        # print(f"   Password: {password}")
        return True
        
    except Exception as e:
        print(f"\n❌ ERROR sending email to {email}: {str(e)}")
        save_password_backup(matricule, password, email, str(e))
        return False



def save_password_backup(matricule, password, email, error=""):
    """Save password to backup file"""
    try:
        os.makedirs('registration_logs', exist_ok=True)
        csv_file = 'registration_logs/passwords_backup.csv'
        
        if not os.path.exists(csv_file):
            with open(csv_file, 'w') as f:
                f.write("Timestamp,Matricule,Email,Password,Error\n")
        
        timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        with open(csv_file, 'a') as f:
            f.write(f'{timestamp},{matricule},{email},{password},"{error}"\n')
        
        print(f"📁 Password saved to backup file: {csv_file}")
        return True
    except Exception as e:
        print(f"❌ Failed to save backup: {e}")
        print(f"\n⚠️  MANUAL RECORD:")
        print(f"   Matricule: {matricule}")
        print(f"   Password: {password}")
        print(f"   Email: {email}")
        return False

# ========== VIEW CLASSES ==========

class CustomAuthToken(ObtainAuthToken):
    permission_classes = [AllowAny]
    
    def post(self, request, *args, **kwargs):
        serializer = UserLoginSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.validated_data['user']
        
        token, created = Token.objects.get_or_create(user=user)
        user_data = UserSerializer(user).data
        
        return Response({
            'token': token.key,
            'user': user_data,
            'role': user.role
        })

class UserViewSet(viewsets.ModelViewSet):
    queryset = User.objects.all()
    serializer_class = UserSerializer
    permission_classes = [IsAuthenticated]
    
    def get_queryset(self):
        user = self.request.user
        
        # Users can only see their own profile unless they're registrar
        if user.role == 'registrar':
            return User.objects.all()
        else:
            return User.objects.filter(id=user.id)
    
    @action(detail=False, methods=['get'])
    def profile(self, request):
        """Get current user's profile"""
        serializer = self.get_serializer(request.user)
        return Response(serializer.data)
    
    @action(detail=False, methods=['post'])
    def change_password(self, request):
        """Change password for authenticated user"""
        user = request.user
        old_password = request.data.get('old_password')
        new_password = request.data.get('new_password')
        
        if not user.check_password(old_password):
            return Response(
                {'error': 'Old password is incorrect'}, 
                status=status.HTTP_400_BAD_REQUEST
            )
        
        user.set_password(new_password)
        user.save()
        
        # Update token
        Token.objects.filter(user=user).delete()
        token = Token.objects.create(user=user)
        
        return Response({
            'message': 'Password changed successfully',
            'token': token.key
        })

class StudentViewSet(viewsets.ModelViewSet):
    queryset = Student.objects.all()
    serializer_class = StudentSerializer
    permission_classes = [IsAuthenticated]
    
    def get_permissions(self):
        # Only registrar can create/update/delete students
        if self.action in ['create', 'update', 'partial_update', 'destroy']:
            return [permissions.IsAuthenticated(), permissions.BasePermission()]
        return super().get_permissions()
    
    def has_permission(self, request, view):
        user = request.user
        
        # Registrar can do everything
        if user.role == 'registrar':
            return True
        
        # Deans can view students in their faculty
        if user.role == 'dean' and self.action in ['list', 'retrieve']:
            if hasattr(user, 'dean_profile') and user.dean_profile:
                return True
        
        # Teachers can view students
        if user.role == 'teacher' and self.action in ['list', 'retrieve']:
            return True
        
        # Students can only view their own profile
        if user.role == 'student' and self.action in ['retrieve']:
            student_id = view.kwargs.get('pk')
            if student_id and hasattr(user, 'student_profile'):
                return str(user.student_profile.id) == student_id
        
        return False
    
    def get_queryset(self):
        user = self.request.user
        
        if user.role == 'registrar':
            return Student.objects.all()
        elif user.role == 'dean' and hasattr(user, 'dean_profile'):
            return Student.objects.filter(faculty=user.dean_profile.faculty)
        elif user.role == 'teacher':
            # Teachers see students in their department
            if hasattr(user, 'teacher_profile'):
                return Student.objects.filter(department=user.teacher_profile.department)
        elif user.role == 'student' and hasattr(user, 'student_profile'):
            return Student.objects.filter(id=user.student_profile.id)
        
        return Student.objects.none()
    
     
    def create(self, request, *args, **kwargs):
        """Override create to ensure user has permission"""
        user = request.user
        
        # Check if user is registrar - if yes, bypass normal checks
        is_registrar = hasattr(user, 'role') and user.role == 'registrar'
        
        if not is_registrar:
            # Non-registrar users can't create students through this endpoint
            return Response(
                {'error': 'Only registrar can create students'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Use the existing registrar create logic but bypass pre-registration
        try:
            serializer = self.get_serializer(data=request.data)
            serializer.is_valid(raise_exception=True)
            
            # Check if matricule already exists
            matricule = serializer.validated_data.get('matricule')
            if Student.objects.filter(matricule=matricule).exists():
                return Response(
                    {'error': 'Student with this matricule already exists'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # For registrar, bypass all pre-registration checks
            print(f"✅ Registrar creating student: {matricule}")
            
            with transaction.atomic():
                # Create student
                student = serializer.save()
                
                # Always create user for the student
                from accounts.models import User
                
                # Check if user already exists
                if User.objects.filter(matric=matricule).exists():
                    print(f"⚠️ User already exists for student {matricule}")
                    # Still return success since student was created
                    return Response(
                        serializer.data, 
                        status=status.HTTP_201_CREATED
                    )
                
                if User.objects.filter(email=student.email).exists():
                    print(f"⚠️ Email already registered for student {matricule}")
                    # Still return success since student was created
                    return Response(
                        serializer.data, 
                        status=status.HTTP_201_CREATED
                    )
                
                # Create user
                user = User.objects.create_user(
                    username=student.matricule.lower(),
                    email=student.email,
                    password="Catuc@2026",  # Default password
                    first_name=student.first_name,
                    last_name=student.last_name,
                    role='student',
                    matric=student.matricule,
                    phone=student.phone,
                    status='ACTIVE',
                    is_active=True
                )
                
                # Link user to student
                student.user_account = user
                student.save()
                
                print(f"✅ Student and user created by registrar: {matricule}")
            
            return Response(
                serializer.data, 
                status=status.HTTP_201_CREATED
            )
            
        except Exception as e:
            print(f"❌ Error creating student as registrar: {str(e)}")
            return Response(
                {'error': str(e)},
                status=status.HTTP_400_BAD_REQUEST
            )

class TeacherViewSet(viewsets.ModelViewSet):
    queryset = Teacher.objects.all()
    serializer_class = TeacherSerializer
    permission_classes = [IsAuthenticated]
    
    def get_permissions(self):
        if self.action in ['create', 'update', 'partial_update', 'destroy']:
            return [permissions.IsAuthenticated(), permissions.BasePermission()]
        return super().get_permissions()
    
    def has_permission(self, request, view):
        user = request.user
        
        if user.role == 'registrar':
            return True
        
        if user.role == 'dean' and self.action in ['list', 'retrieve']:
            if hasattr(user, 'dean_profile') and user.dean_profile:
                return True
        
        if user.role == 'teacher' and self.action in ['retrieve']:
            teacher_id = view.kwargs.get('pk')
            if teacher_id and hasattr(user, 'teacher_profile'):
                return str(user.teacher_profile.id) == teacher_id
        
        return False
    
    def get_queryset(self):
        user = self.request.user
        
        if user.role == 'registrar':
            return Teacher.objects.all()
        elif user.role == 'dean' and hasattr(user, 'dean_profile'):
            return Teacher.objects.filter(faculty=user.dean_profile.faculty)
        elif user.role == 'teacher':
            if hasattr(user, 'teacher_profile'):
                return Teacher.objects.filter(id=user.teacher_profile.id)
        
        return Teacher.objects.none()

class DeanViewSet(viewsets.ModelViewSet):
    queryset = Dean.objects.all()
    serializer_class = DeanSerializer
    permission_classes = [IsAuthenticated]
    
    def get_permissions(self):
        if self.action in ['create', 'update', 'partial_update', 'destroy']:
            return [permissions.IsAuthenticated(), permissions.BasePermission()]
        return super().get_permissions()
    
    def has_permission(self, request, view):
        user = request.user
        
        if user.role == 'registrar':
            return True
        
        if user.role == 'dean' and self.action in ['retrieve']:
            dean_id = view.kwargs.get('pk')
            if dean_id and hasattr(user, 'dean_profile'):
                return str(user.dean_profile.id) == dean_id
        
        return False

class FacultyViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = Faculty.objects.all()
    serializer_class = FacultySerializer
    permission_classes = [IsAuthenticated]

class DepartmentViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = Department.objects.all()
    serializer_class = DepartmentSerializer
    permission_classes = [IsAuthenticated]
    
    @action(detail=False, methods=['get'])
    def by_faculty(self, request):
        """Get departments by faculty ID"""
        faculty_id = request.query_params.get('faculty_id')
        if faculty_id:
            departments = Department.objects.filter(faculty_id=faculty_id)
            serializer = self.get_serializer(departments, many=True)
            return Response(serializer.data)
        return Response([])

class DashboardView(generics.GenericAPIView):
    permission_classes = [IsAuthenticated]
    
    def get(self, request):
        user = request.user
        data = {}
        
        if user.role == 'registrar':
            data = {
                'total_students': Student.objects.count(),
                'total_teachers': Teacher.objects.count(),
                'total_deans': Dean.objects.count(),
                'total_faculties': Faculty.objects.count(),
            }
        elif user.role == 'dean' and hasattr(user, 'dean_profile'):
            faculty = user.dean_profile.faculty
            data = {
                'faculty': FacultySerializer(faculty).data,
                'student_count': Student.objects.filter(faculty=faculty).count(),
                'teacher_count': Teacher.objects.filter(faculty=faculty).count(),
                'department_count': Department.objects.filter(faculty=faculty).count(),
            }
        elif user.role == 'teacher' and hasattr(user, 'teacher_profile'):
            department = user.teacher_profile.department
            data = {
                'department': DepartmentSerializer(department).data,
                'student_count': Student.objects.filter(department=department).count(),
            }
        elif user.role == 'student' and hasattr(user, 'student_profile'):
            data = {
                'student': StudentSerializer(user.student_profile).data,
                'courses': [],  # You can add courses later
            }
        
        return Response(data)

# ========== CORRECTED REGISTRATION VIEWS ==========

@api_view(['POST'])
@permission_classes([permissions.AllowAny])
def check_matricule(request):
    """Check if matricule exists in pre-registered list"""
    matricule = request.data.get('matricule', '').strip().upper()
    
    if not matricule:
        return Response(
            {'error': 'Matricule is required'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    # Check if already registered as user
    if User.objects.filter(matric=matricule).exists():
        return Response({
            'exists': False,
            'registered': True,
            'message': 'This matricule is already registered. Please login or contact admin.'
        })
    
    # Check if in pre-registered list
    try:
        pre_reg = PreRegisteredMatricule.objects.get(matricule=matricule)
        
        if pre_reg.is_used:
            return Response({
                'exists': True,
                'registered': True,
                'message': 'This matricule has already been used for registration.'
            })
        
        return Response({
            'exists': True,
            'registered': False,
            'matricule': matricule,
            'message': 'Matricule found and available for registration'
        })
        
    except PreRegisteredMatricule.DoesNotExist:
        return Response({
            'exists': False,
            'registered': False,
            'message': 'Matricule not found in pre-registered list. Your request will need admin approval.'
        })


# ... (keep all other imports and functions above) ...

@api_view(['POST'])
@permission_classes([permissions.AllowAny])
def register_student(request):
    """Register a new student WITH PASSWORD from user"""
    data = request.data
    
    # Required fields (remove matricule for new students)
    required_fields = ['first_name', 'last_name', 'full_name', 'gender', 
                      'email', 'phone', 'address', 'faculty_id', 
                      'department_id', 'level', 'password', 'confirm_password',
                      'registration_type']
    
    for field in required_fields:
        if field not in data:
            return Response(
                {'error': f'{field.replace("_", " ").title()} is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
    
    email = data['email'].strip().lower()
    password = data['password']
    confirm_password = data['confirm_password']
    registration_type = data['registration_type']
    
    # Validate passwords match
    if password != confirm_password:
        return Response(
            {'error': 'Passwords do not match'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    # Validate password strength
    if len(password) < 6:
        return Response(
            {'error': 'Password must be at least 6 characters'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    # Check if email already exists
    if User.objects.filter(email=email).exists():
        return Response(
            {'error': 'Email already registered'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    # Validate faculty and department exist
    try:
        faculty = Faculty.objects.get(id=data['faculty_id'])
        department = Department.objects.get(id=data['department_id'])
    except (Faculty.DoesNotExist, Department.DoesNotExist):
        return Response(
            {'error': 'Invalid faculty or department'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    try:
        with transaction.atomic():
            if registration_type == 'old':
                # OLD STUDENT LOGIC (uses provided matricule)
                matricule = data.get('matricule', '').strip().upper()
                
                if not matricule:
                    return Response(
                        {'error': 'Matricule is required for old students'},
                        status=status.HTTP_400_BAD_REQUEST
                    )
                
                # Check if already registered
                if User.objects.filter(matric=matricule).exists():
                    return Response(
                        {'error': 'This matricule is already registered'},
                        status=status.HTTP_400_BAD_REQUEST
                    )
                
                # Rest of old student logic remains the same...
                try:
                    pre_reg = PreRegisteredMatricule.objects.get(
                        matricule=matricule,
                        is_used=False
                    )
                    
                    # ========== AUTO-APPROVE for pre-registered old students ==========
                    # 1. CREATE USER WITH PROVIDED PASSWORD
                    user = User.objects.create_user(
                        username=matricule.lower(),
                        email=email,
                        password=password,  # Use the password from user
                        first_name=data['first_name'],
                        last_name=data['last_name'],
                        role='student',
                        matric=matricule,
                        phone=data['phone'],
                        status='ACTIVE',
                        is_active=True
                    )
                    
                    # 2. Create Student record and link to user
                    student = Student.objects.create(
                        matricule=matricule,
                        first_name=data['first_name'],
                        last_name=data['last_name'],
                        gender=data['gender'],
                        email=email,
                        phone=data['phone'],
                        address=data['address'],
                        faculty=faculty,
                        department=department,
                        level=data['level'],
                        user_account=user
                    )
                    
                    # 3. Mark pre-registered as used
                    pre_reg.is_used = True
                    pre_reg.save()
                    
                    # 4. Send welcome email
                    email_sent = send_new_student_welcome_email(email, matricule, password)
                    
                    return Response({
                        'success': True,
                        'message': 'Registration successful! You can now login.',
                        'matricule': matricule,
                        'status': 'AUTO_APPROVED',
                        'email_sent': email_sent,
                    }, status=status.HTTP_201_CREATED)
                    
                except PreRegisteredMatricule.DoesNotExist:
                    # Old student but not pre-registered - goes to pending
                    return _create_pending_request(data, matricule, email, faculty, department, registration_type)
            
            else:  # registration_type == 'new'
                # NEW STUDENT LOGIC - Generate matricule
                matricule = generate_matricule_number()
                
                print(f"🔢 Generated matricule for new student: {matricule}")
                
                # Create pending registration request with generated matricule
                if StudentRegistrationRequest.objects.filter(matricule=matricule).exists():
                    # If by chance it exists, generate another one
                    matricule = generate_matricule_number()
                    print(f"🔢 Regenerated matricule: {matricule}")
                
                # Create pending registration request
                request_obj = StudentRegistrationRequest.objects.create(
                    matricule=matricule,
                    first_name=data['first_name'],
                    last_name=data['last_name'],
                    full_name=data.get('full_name', ''),
                    gender=data['gender'],
                    email=email,
                    phone=data['phone'],
                    address=data['address'],
                    faculty_id=data['faculty_id'],
                    department_id=data['department_id'],
                    level=data['level'],
                    status='PENDING',
                    registration_type=registration_type,
                    password=password  # Store password for when approved
                )
                
                # Also add to pre-registered list so admin can approve later
                PreRegisteredMatricule.objects.create(
                    matricule=matricule,
                    is_used=False
                )
                
                print(f"✅ Created pending request for new student with matricule: {matricule}")
                
                return Response({
                    'success': True,
                    'message': 'Registration request submitted successfully. It will be reviewed by administration.',
                    'matricule': matricule,
                    'status': 'PENDING_APPROVAL',
                    'request_id': request_obj.id,
                    'note': f'Generated matricule: {matricule}'
                }, status=status.HTTP_201_CREATED)
                
    except Exception as e:
        print(f"❌ Error in register_student: {str(e)}")
        return Response(
            {'error': str(e)},
            status=status.HTTP_400_BAD_REQUEST
        )

def _create_pending_request(data, matricule, email, faculty, department, registration_type):
    """Helper to create pending registration request"""
    if StudentRegistrationRequest.objects.filter(matricule=matricule).exists():
        return Response(
            {'error': 'A registration request with this matricule already exists and is pending review'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    # Create pending registration request
    request_obj = StudentRegistrationRequest.objects.create(
        matricule=matricule,
        first_name=data['first_name'],
        last_name=data['last_name'],
        full_name=data.get('full_name', ''),
        gender=data['gender'],
        email=email,
        phone=data['phone'],
        address=data['address'],
        faculty_id=data['faculty_id'],
        department_id=data['department_id'],
        level=data['level'],
        status='PENDING',
        registration_type=registration_type,
        password=data['password']  # Store password for when approved
    )
    
    return Response({
        'success': True,
        'message': 'Registration request submitted successfully. It will be reviewed by administration.',
        'matricule': matricule,
        'status': 'PENDING_APPROVAL',
        'request_id': request_obj.id,
    }, status=status.HTTP_201_CREATED)

def send_welcome_email(email, matricule):
    """Send welcome email (no password included)"""
    try:
        subject = f'Welcome to CATUC University - {matricule}'
        
        message = f"""
Welcome to CATUC University!

Dear Student,

Your registration has been successfully completed.

Your login credentials:
Matricule: {matricule}
Password: [The password you set during registration]

You can now login to the CATUC Student Portal using your matricule and password.

For assistance, please contact the administration.

Best regards,
CATUC University Administration
"""
        
        send_mail(
            subject=subject,
            message=message,
            from_email=settings.DEFAULT_FROM_EMAIL,
            recipient_list=[email],
            fail_silently=False,
        )
        
        return True
        
    except Exception as e:
        print(f"❌ ERROR sending welcome email to {email}: {str(e)}")
        return False

# ... (keep all other functions below) ...


@api_view(['POST'])
@permission_classes([permissions.AllowAny])
def login_student(request):
    """Login with matricule and password (for students)"""
    matricule = request.data.get('matricule', '').strip().upper()
    password = request.data.get('password', '')
    
    if not matricule or not password:
        return Response(
            {'error': 'Matricule and password are required'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    try:
        # Find user by matricule
        user = User.objects.get(matric=matricule)
        
        # Check password
        if not user.check_password(password):
            return Response(
                {'error': 'Invalid credentials'},
                status=status.HTTP_401_UNAUTHORIZED
            )
        
        # FIX: Use Django's is_active instead of custom status
        if not user.is_active:
            return Response({
                'error': 'Account is not active',
                'status': user.status,
                'message': 'Your account is not active. Please contact admin.'
            }, status=status.HTTP_403_FORBIDDEN)
        
        # Generate or get auth token
        token, created = Token.objects.get_or_create(user=user)
        
        return Response({
            'success': True,
            'token': token.key,
            'user': {
                'id': user.id,
                'matricule': user.matric,
                'email': user.email,
                'first_name': user.first_name,
                'last_name': user.last_name,
                'role': user.role,
                'status': user.status
            },
            'message': 'Login successful'
        })
        
    except User.DoesNotExist:
        return Response(
            {'error': 'Matricule not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        return Response(
            {'error': str(e)},
            status=status.HTTP_400_BAD_REQUEST
        )
    
# Update the unified_login function in views.py
@api_view(['POST'])
@permission_classes([permissions.AllowAny])
def unified_login(request):
    """Unified login for all user types - save everything as 'matric' for Flutter"""
    identifier = request.data.get('identifier', '').strip()
    password = request.data.get('password', '')
    
    if not identifier or not password:
        return Response(
            {'error': 'Identifier and password are required'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    try:
        # Try to find user by different identifiers
        user = None
        
        # Check if it's matricule (student)
        if User.objects.filter(matric=identifier).exists():
            user = User.objects.get(matric=identifier)
        # Check if it's staff_id (teacher)
        elif User.objects.filter(staff_id=identifier).exists():
            user = User.objects.get(staff_id=identifier)
        # Check if it's dean_id (dean)
        elif User.objects.filter(dean_id=identifier).exists():
            user = User.objects.get(dean_id=identifier)
        # Check if it's username (registrar, stud_affairs, or others)
        elif User.objects.filter(username=identifier).exists():
            user = User.objects.get(username=identifier)
        # Check if it's email
        elif User.objects.filter(email=identifier).exists():
            user = User.objects.get(email=identifier)
        
        if not user:
            return Response(
                {'error': 'User not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Check password
        if not user.check_password(password):
            return Response(
                {'error': 'Invalid credentials'},
                status=status.HTTP_401_UNAUTHORIZED
            )
        
        if not user.is_active:
            return Response({
                'error': 'Account is not active',
                'status': user.status,
                'message': 'Your account is not active. Please contact admin.'
            }, status=status.HTTP_403_FORBIDDEN)
        
        # Generate or get auth token
        token, created = Token.objects.get_or_create(user=user)
        
        # Get the identifier to save as "matric" for Flutter messaging system
        # This is CRITICAL for your existing messaging system
        matric_field = ""
        if user.role == 'student':
            matric_field = user.matric
        elif user.role == 'teacher':
            matric_field = user.staff_id
        elif user.role == 'dean':
            matric_field = user.dean_id
        else:  # registrar, stud_affairs
            matric_field = user.username  # Save username as matric for admins
        
        return Response({
            'success': True,
            'token': token.key,
            'user': {
                'id': user.id,
                'matric': matric_field,  # ⚠️ ALWAYS SEND AS 'matric'
                'email': user.email,
                'first_name': user.first_name,
                'last_name': user.last_name,
                'role': user.role,
                'status': user.status,
                'profile_picture': user.profile_picture.url if user.profile_picture else '',
                # Send original fields too for reference
                'original_matric': user.matric if user.role == 'student' else None,
                'staff_id': user.staff_id if user.role == 'teacher' else None,
                'dean_id': user.dean_id if user.role == 'dean' else None,
                'username': user.username
            },
            'message': 'Login successful'
        })
        
    except User.DoesNotExist:
        return Response(
            {'error': 'User not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        return Response(
            {'error': str(e)},
            status=status.HTTP_400_BAD_REQUEST
        )


@api_view(['GET'])
@permission_classes([permissions.AllowAny])
def get_faculties_list(request):
    """Get all faculties (public endpoint)"""
    faculties = Faculty.objects.all().order_by('name')
    data = [
        {
            'id': f.id,
            'name': f.name,
            'code': f.code
        }
        for f in faculties
    ]
    return Response(data)

@api_view(['GET'])
@permission_classes([permissions.AllowAny])
def get_departments_list(request):
    """Get departments by faculty ID (public endpoint)"""
    faculty_id = request.query_params.get('faculty_id')
    
    if not faculty_id:
        return Response(
            {'error': 'faculty_id is required'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    departments = Department.objects.filter(faculty_id=faculty_id).order_by('name')
    data = [
        {
            'id': d.id,
            'name': d.name,
            'code': d.code,
            'faculty_id': d.faculty_id
        }
        for d in departments
    ]
    return Response(data)

# In accounts/views.py - FIXED get_pending_requests function
@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def get_pending_requests(request):
    """Get all pending registration requests (admin only)"""
    if request.user.role not in ['registrar', 'dean']:
        return Response(
            {'error': 'Permission denied'},
            status=status.HTTP_403_FORBIDDEN
        )
    
    try:
        # Get pending requests
        requests = StudentRegistrationRequest.objects.filter(status='PENDING').order_by('-submitted_at')
        
        data = []
        for req in requests:
            try:
                faculty = Faculty.objects.get(id=req.faculty_id)
                faculty_data = {
                    'id': faculty.id,
                    'name': faculty.name,
                    'code': faculty.code
                }
            except Faculty.DoesNotExist:
                faculty_data = {
                    'id': req.faculty_id,
                    'name': 'Unknown Faculty',
                    'code': 'UNK'
                }
            
            try:
                department = Department.objects.get(id=req.department_id)
                department_data = {
                    'id': department.id,
                    'name': department.name,
                    'code': department.code
                }
            except Department.DoesNotExist:
                department_data = {
                    'id': req.department_id,
                    'name': 'Unknown Department',
                    'code': 'UNK'
                }
            
            data.append({
                'id': req.id,
                'matricule': req.matricule,
                'full_name': f"{req.first_name} {req.last_name}",
                'first_name': req.first_name,
                'last_name': req.last_name,
                'gender': req.gender,
                'email': req.email,
                'phone': req.phone,
                'faculty': faculty_data,
                'department': department_data,
                'level': req.level,
                'submitted_at': req.submitted_at.isoformat() if req.submitted_at else None,
                'address': req.address,
                'status': req.status,
                'registration_type': req.registration_type
            })
        
        print(f"✅ Found {len(data)} pending requests")
        return Response(data)
        
    except Exception as e:
        print(f"❌ Error in get_pending_requests: {e}")
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['POST'])
@permission_classes([permissions.IsAuthenticated])
def approve_request(request, request_id):
    """Approve a pending registration request (admin only)"""
    if request.user.role not in ['registrar', 'dean']:
        return Response(
            {'error': 'Permission denied'},
            status=status.HTTP_403_FORBIDDEN
        )
    
    try:
        registration_request = StudentRegistrationRequest.objects.get(id=request_id, status='PENDING')
        
        with transaction.atomic():
            # Get faculty and department
            try:
                faculty = Faculty.objects.get(id=registration_request.faculty_id)
                department = Department.objects.get(id=registration_request.department_id)
            except (Faculty.DoesNotExist, Department.DoesNotExist):
                return Response(
                    {'error': 'Invalid faculty or department'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # Generate password
            password = ''.join(random.choice(string.ascii_letters + string.digits) for _ in range(8))
            
            # 1. CREATE USER FIRST (IMPORTANT FIX)
            user = User.objects.create_user(
                username=registration_request.matricule.lower(),
                email=registration_request.email,
                password=password,
                first_name=registration_request.first_name,
                last_name=registration_request.last_name,
                role='student',
                matric=registration_request.matricule,
                phone=registration_request.phone,
                status='ACTIVE',
                is_active=True,
                approved_by=request.user,
                approved_at=timezone.now()
            )
            
            # 2. Create Student record and link to user
            student = Student.objects.create(
                matricule=registration_request.matricule,
                first_name=registration_request.first_name,
                last_name=registration_request.last_name,
                gender=registration_request.gender,
                email=registration_request.email,
                phone=registration_request.phone,
                address=registration_request.address,
                faculty=faculty,
                department=department,
                level=registration_request.level,
                user_account=user  # LINK THE USER
            )
            
            # 3. Update registration request
            registration_request.status = 'PROCESSED'
            registration_request.reviewed_by = request.user
            registration_request.reviewed_at = timezone.now()
            registration_request.generated_password = password
            registration_request.user_account = user
            registration_request.processed_at = timezone.now()
            registration_request.save()
            
            # 4. Send email
            email_sent = send_registration_email(
                registration_request.email, 
                registration_request.matricule, 
                password,
                auto_approved=False
            )
            
            return Response({
                'success': True,
                'message': 'Registration request approved successfully',
                'matricule': registration_request.matricule,
                'email': registration_request.email,
                'email_sent': email_sent,
                'note': f"Password has been sent to {registration_request.email}"
            })
            
    except StudentRegistrationRequest.DoesNotExist:
        return Response(
            {'error': 'Request not found or already processed'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        return Response(
            {'error': str(e)},
            status=status.HTTP_400_BAD_REQUEST
        )

@api_view(['POST'])
@permission_classes([permissions.IsAuthenticated])
def reject_request(request, request_id):
    """Reject a pending registration request (admin only)"""
    if request.user.role not in ['registrar', 'dean']:
        return Response(
            {'error': 'Permission denied'},
            status=status.HTTP_403_FORBIDDEN
        )
    
    reason = request.data.get('reason', '')
    
    if not reason:
        return Response(
            {'error': 'Rejection reason is required'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    try:
        registration_request = StudentRegistrationRequest.objects.get(id=request_id, status='PENDING')
        
        registration_request.status = 'REJECTED'
        registration_request.reviewed_by = request.user
        registration_request.reviewed_at = timezone.now()
        registration_request.rejection_reason = reason
        registration_request.save()
        
        return Response({
            'success': True,
            'message': 'Registration request rejected',
            'matricule': registration_request.matricule
        })
        
    except StudentRegistrationRequest.DoesNotExist:
        return Response(
            {'error': 'Request not found or already processed'},
            status=status.HTTP_404_NOT_FOUND
        )
    

# Add this function to accounts/views.py
@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_dashboard_stats(request):
    """Get dashboard statistics for registrar"""
    if request.user.role != 'registrar':
        return Response(
            {'error': 'Permission denied'},
            status=status.HTTP_403_FORBIDDEN
        )
    
    try:
        # Get counts from database
        total_students = Student.objects.count()
        total_teachers = Teacher.objects.count()
        total_deans = Dean.objects.count()
        total_faculties = Faculty.objects.count()
        total_departments = Department.objects.count()
        
        # Get pending registration requests
        pending_requests = StudentRegistrationRequest.objects.filter(
            status='PENDING'
        ).count()
        
        # Get recent registrations (last 7 days)
        seven_days_ago = timezone.now() - timezone.timedelta(days=7)
        recent_registrations = Student.objects.filter(
            created_at__gte=seven_days_ago
        ).count()
        
        # Get top faculties by student count
        faculties_data = []
        for faculty in Faculty.objects.all():
            student_count = Student.objects.filter(faculty=faculty).count()
            if student_count > 0:
                faculties_data.append({
                    'id': faculty.id,
                    'name': faculty.name,
                    'code': faculty.code,
                    'student_count': student_count,
                })
        
        # Sort by student count (descending)
        faculties_data.sort(key=lambda x: x['student_count'], reverse=True)
        
        # Get recent activity (last 10 activities)
        from django.contrib.admin.models import LogEntry
        from django.contrib.contenttypes.models import ContentType
        
        recent_activity = []
        
        # Get recent student registrations
        recent_students = Student.objects.order_by('-created_at')[:5]
        for student in recent_students:
            recent_activity.append({
                'type': 'student_registered',
                'title': 'New Student Registered',
                'description': f'{student.full_name} ({student.matricule}) joined {student.faculty}',
                'time': student.created_at,
                'icon': 'person_add',
                'color': 'green',
            })
        
        # Get recent teacher registrations
        recent_teachers = Teacher.objects.order_by('-created_at')[:3]
        for teacher in recent_teachers:
            recent_activity.append({
                'type': 'teacher_registered',
                'title': 'New Teacher Added',
                'description': f'{teacher.full_name} ({teacher.teacher_id}) joined {teacher.department}',
                'time': teacher.created_at,
                'icon': 'school',
                'color': 'blue',
            })
        
        # Sort by time (most recent first)
        recent_activity.sort(key=lambda x: x['time'], reverse=True)
        recent_activity = recent_activity[:10]
        
        return Response({
            'success': True,
            'data': {
                'counts': {
                    'total_students': total_students,
                    'total_teachers': total_teachers,
                    'total_deans': total_deans,
                    'total_faculties': total_faculties,
                    'total_departments': total_departments,
                    'pending_requests': pending_requests,
                    'recent_registrations': recent_registrations,
                },
                'faculties': faculties_data[:4],  # Top 4 faculties
                'recent_activity': recent_activity,
            }
        })
        
    except Exception as e:
        print(f'Error getting dashboard stats: {e}')
        return Response({
            'success': False,
            'error': str(e)
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)



@api_view(['POST'])
@permission_classes([permissions.IsAuthenticated])
def bulk_upload_matricules(request):
    """Bulk upload matricules for pre-registration"""
    if request.user.role != 'registrar':
        return Response(
            {'error': 'Permission denied'},
            status=status.HTTP_403_FORBIDDEN
        )
    
    matricules = request.data.get('matricules', [])
    
    if not isinstance(matricules, list):
        return Response(
            {'error': 'Matricules must be a list'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    if not matricules:
        return Response(
            {'error': 'No matricules provided'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    created_count = 0
    skipped_count = 0
    
    try:
        with transaction.atomic():
            for matricule in matricules:
                matricule = str(matricule).strip().upper()
                
                if not matricule:
                    continue
                
                # Check if already exists
                if PreRegisteredMatricule.objects.filter(matricule=matricule).exists():
                    skipped_count += 1
                    continue
                
                # Create pre-registered matricule
                PreRegisteredMatricule.objects.create(
                    matricule=matricule,
                    is_used=False
                )
                created_count += 1
            
            return Response({
                'success': True,
                'message': f'Successfully added {created_count} matricules ({skipped_count} already existed)',
                'created_count': created_count,
                'skipped_count': skipped_count,
                'total_count': len(matricules)
            }, status=status.HTTP_201_CREATED)
            
    except Exception as e:
        return Response(
            {'error': str(e)},
            status=status.HTTP_400_BAD_REQUEST
        )


# In accounts/views.py - Add this helper function at the top
import random

def generate_matricule_number():
    """Generate a unique matricule number with MAT- prefix"""
    # Generate 4 random digits
    random_digits = ''.join(random.choice('0123456789') for _ in range(4))
    
    # Format: MAT-XXXX
    matricule = f"MAT-{random_digits}"
    
    # Check if matricule already exists in requests
    while (StudentRegistrationRequest.objects.filter(matricule=matricule).exists() or 
           User.objects.filter(matric=matricule).exists() or
           PreRegisteredMatricule.objects.filter(matricule=matricule).exists()):
        # Generate new one if it exists
        random_digits = ''.join(random.choice('0123456789') for _ in range(4))
        matricule = f"MAT-{random_digits}"
    
    return matricule

def send_new_student_welcome_email(email, matricule, password):
    """Send welcome email to newly registered student"""
    try:
        subject = f'Welcome to CATUC University - Your Matricule: {matricule}'
        
        message = f"""
CATUC UNIVERSITY - STUDENT PORTAL

Dear New Student,

Welcome to CATUC University!

Your registration has been successfully submitted and is pending administrative approval.

Your generated matricule number: {matricule}
Your chosen password: [The password you set during registration]

Important Information:
1. Your registration is currently under review
2. You will receive another email once approved
3. Keep your matricule number safe
4. You can use your matricule to check approval status

Approval Process:
- Your request will be reviewed within 2-3 business days
- Once approved, you'll receive login credentials
- You can then access all student portal features

For any inquiries, please contact the registrar's office.

Best regards,
CATUC University Administration
"""
        
        send_mail(
            subject=subject,
            message=message,
            from_email=settings.DEFAULT_FROM_EMAIL,
            recipient_list=[email],
            fail_silently=False,
        )
        
        print(f"✅ Welcome email sent to new student: {email}")
        print(f"   Matricule: {matricule}")
        return True
        
    except Exception as e:
        print(f"❌ ERROR sending welcome email to {email}: {str(e)}")
        # Save to backup file
        save_password_backup(matricule, password, email, str(e))
        return False
    

