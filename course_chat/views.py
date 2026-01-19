# from django.shortcuts import render

# # Create your views here.
# from rest_framework import viewsets, status, permissions
# from rest_framework.decorators import action
# from rest_framework.response import Response
# from django.shortcuts import get_object_or_404
# from django.db.models import Q
# from .models import CourseChat, CourseAnnouncement, CourseMaterial
# from .serializers import (
#     CourseChatSerializer, CourseAnnouncementSerializer, 
#     CourseMaterialSerializer
# )
# from registrar.models import Course, CourseEnrollment
# from messaging.models import Participant
# from django.utils import timezone
# from rest_framework.exceptions import PermissionDenied

# class IsTeacherOrReadOnly(permissions.BasePermission):
#     """Custom permission for course chats"""
    
#     def has_permission(self, request, view):
#         if view.action in ['list', 'retrieve']:
#             return True
        
#         # For create/update/delete, check if user is teacher
#         if request.user.is_authenticated:
#             return hasattr(request.user, 'teacher')
#         return False


# class CourseChatViewSet(viewsets.ReadOnlyModelViewSet):
#     """ViewSet for Course Chats"""
#     serializer_class = CourseChatSerializer
#     permission_classes = [permissions.IsAuthenticated]
#     pagination_class = None
    
#     def get_queryset(self):
#         user = self.request.user
        
#         # Teachers can see all their course chats
#         if hasattr(user, 'teacher'):
#             return CourseChat.objects.filter(
#                 teacher=user
#             ).select_related(
#                 'course', 'conversation', 'teacher'
#             )
        
#         # Students can see only their enrolled courses
#         elif hasattr(user, 'student_user_account'):
#             # Get enrolled course IDs
#             enrolled_courses = CourseEnrollment.objects.filter(
#                 student=user.student_user_account,
#                 is_active=True
#             ).values_list('course_id', flat=True)
            
#             return CourseChat.objects.filter(
#                 course_id__in=enrolled_courses
#             ).select_related(
#                 'course', 'conversation', 'teacher'
#             )
        
#         return CourseChat.objects.none()

#     @action(detail=True, methods=['get'])
#     def announcements(self, request, pk=None):
#         """Get announcements for a course chat"""
#         course_chat = self.get_object()
#         announcements = course_chat.announcements.filter(
#             Q(expires_at__isnull=True) | Q(expires_at__gt=timezone.now())
#         ).order_by('-is_pinned', '-created_at')
        
#         serializer = CourseAnnouncementSerializer(announcements, many=True)
#         return Response(serializer.data)
    
#     @action(detail=True, methods=['get'])
#     def materials(self, request, pk=None):
#         """Get course materials"""
#         course_chat = self.get_object()
#         materials = course_chat.materials.filter(is_visible=True)
        
#         serializer = CourseMaterialSerializer(materials, many=True)
#         return Response(serializer.data)
    
#     @action(detail=True, methods=['get'])
#     def members(self, request, pk=None):
#         """Get course chat members"""
#         course_chat = self.get_object()
#         participants = course_chat.conversation.participants.select_related(
#             'user__teacher', 'user__student_user_account'
#         )
        
#         members_data = []
#         for participant in participants:
#             user = participant.user
            
#             # Determine user type and info
#             if hasattr(user, 'teacher'):
#                 user_type = 'teacher'
#                 name = user.teacher.full_name
#                 identifier = user.teacher.teacher_id
#             elif hasattr(user, 'student_user_account'):
#                 user_type = 'student'
#                 name = user.student_user_account.full_name
#                 identifier = user.student_user_account.matricule
#             else:
#                 user_type = 'user'
#                 name = user.get_full_name()
#                 identifier = user.email
            
#             members_data.append({
#                 'id': user.id,
#                 'name': name,
#                 'user_type': user_type,
#                 'identifier': identifier,
#                 'is_admin': participant.is_admin,
#                 'is_teacher': hasattr(user, 'teacher'),
#                 'joined_at': participant.joined_at,
#             })
        
#         return Response(members_data)


# class CourseAnnouncementViewSet(viewsets.ModelViewSet):
#     """ViewSet for Course Announcements"""
#     serializer_class = CourseAnnouncementSerializer
#     permission_classes = [permissions.IsAuthenticated, IsTeacherOrReadOnly]
    
#     def get_queryset(self):
#         user = self.request.user
        
#         # Teachers can manage their announcements
#         if hasattr(user, 'teacher'):
#             return CourseAnnouncement.objects.filter(
#                 course_chat__teacher=user
#             ).order_by('-is_pinned', '-created_at')
        
#         # Students can only view active announcements
#         return CourseAnnouncement.objects.filter(
#             Q(expires_at__isnull=True) | Q(expires_at__gt=timezone.now()),
#             course_chat__conversation__participants__user=user
#         ).order_by('-is_pinned', '-created_at').distinct()
    
#     def perform_create(self, serializer):
#         course_chat_id = self.request.data.get('course_chat')
#         course_chat = get_object_or_404(CourseChat, id=course_chat_id)
        
#         # Verify the user is the teacher of this course
#         if course_chat.teacher != self.request.user:
#             raise PermissionDenied("Only the course teacher can create announcements")
        
#         serializer.save(created_by=self.request.user, course_chat=course_chat)
    
#     def perform_update(self, serializer):
#         # Verify the user is the teacher of this course
#         announcement = self.get_object()
#         if announcement.created_by != self.request.user:
#             raise PermissionDenied("Only the creator can update announcements")
        
#         serializer.save()


# class CourseMaterialViewSet(viewsets.ModelViewSet):
#     """ViewSet for Course Materials"""
#     serializer_class = CourseMaterialSerializer
#     permission_classes = [permissions.IsAuthenticated, IsTeacherOrReadOnly]
    
#     def get_queryset(self):
#         user = self.request.user
        
#         # Teachers can manage their materials
#         if hasattr(user, 'teacher'):
#             return CourseMaterial.objects.filter(
#                 uploaded_by=user
#             ).order_by('-uploaded_at')
        
#         # Students can only view visible materials
#         return CourseMaterial.objects.filter(
#             is_visible=True,
#             course_chat__conversation__participants__user=user
#         ).order_by('-uploaded_at').distinct()
    
#     def perform_create(self, serializer):
#         course_chat_id = self.request.data.get('course_chat')
#         course_chat = get_object_or_404(CourseChat, id=course_chat_id)
        
#         # Verify the user is the teacher of this course
#         if course_chat.teacher != self.request.user:
#             raise PermissionDenied("Only the course teacher can upload materials")
        
#         serializer.save(uploaded_by=self.request.user, course_chat=course_chat)