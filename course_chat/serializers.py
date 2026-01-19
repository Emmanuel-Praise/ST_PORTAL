# from rest_framework import serializers
# from .models import CourseChat, CourseAnnouncement, CourseMaterial
# from registrar.models import Course
# from accounts.serializers import UserSerializer
# from messaging.serializers import ConversationSerializer

# class CourseChatSerializer(serializers.ModelSerializer):
#     """Serializer for CourseChat"""
#     course_info = serializers.SerializerMethodField()
#     conversation = ConversationSerializer(read_only=True)
#     teacher_info = serializers.SerializerMethodField()
#     members_count = serializers.SerializerMethodField()
    
#     class Meta:
#         model = CourseChat
#         fields = [
#             'id', 'course', 'course_info', 'conversation', 
#             'teacher', 'teacher_info', 'created_at', 'members_count'
#         ]
    
#     def get_course_info(self, obj):
#         return {
#             'id': obj.course.id,
#             'code': obj.course.code,
#             'name': obj.course.name,
#             'teacher_name': obj.course.teacher.full_name,
#             'faculty': obj.course.faculty.name if obj.course.faculty else None,
#             'department': obj.course.department.name if obj.course.department else None,
#             'level': obj.course.level,
#             'credits': obj.course.credits,
#             'semester': obj.course.semester,
#         }
    
#     def get_teacher_info(self, obj):
#         if obj.teacher.teacher:
#             return {
#                 'id': obj.teacher.id,
#                 'name': obj.teacher.teacher.full_name,
#                 'teacher_id': obj.teacher.teacher.teacher_id,
#                 'email': obj.teacher.email,
#             }
#         return {
#             'id': obj.teacher.id,
#             'name': obj.teacher.get_full_name(),
#             'email': obj.teacher.email,
#         }
    
#     def get_members_count(self, obj):
#         return obj.conversation.participants.count()


# class CourseAnnouncementSerializer(serializers.ModelSerializer):
#     """Serializer for Course Announcements"""
#     created_by_info = serializers.SerializerMethodField()
#     formatted_date = serializers.SerializerMethodField()
    
#     class Meta:
#         model = CourseAnnouncement
#         fields = [
#             'id', 'title', 'content', 'announcement_type', 
#             'is_pinned', 'is_important', 'file', 'created_by',
#             'created_by_info', 'created_at', 'updated_at',
#             'expires_at', 'is_active', 'formatted_date'
#         ]
    
#     def get_created_by_info(self, obj):
#         if obj.created_by.teacher:
#             return {
#                 'id': obj.created_by.id,
#                 'name': obj.created_by.teacher.full_name,
#                 'role': 'teacher',
#                 'title': obj.created_by.teacher.title,
#             }
#         elif obj.created_by.student_user_account:
#             return {
#                 'id': obj.created_by.id,
#                 'name': obj.created_by.student_user_account.full_name,
#                 'role': 'student',
#                 'matricule': obj.created_by.student_user_account.matricule,
#             }
#         else:
#             return {
#                 'id': obj.created_by.id,
#                 'name': obj.created_by.get_full_name(),
#                 'role': 'user',
#             }
    
#     def get_formatted_date(self, obj):
#         return obj.created_at.strftime('%B %d, %Y at %I:%M %p')


# class CourseMaterialSerializer(serializers.ModelSerializer):
#     """Serializer for Course Materials"""
#     uploaded_by_info = serializers.SerializerMethodField()
#     formatted_size = serializers.SerializerMethodField()
#     formatted_date = serializers.SerializerMethodField()
    
#     class Meta:
#         model = CourseMaterial
#         fields = [
#             'id', 'title', 'description', 'file', 'file_size',
#             'file_type', 'uploaded_by', 'uploaded_by_info',
#             'formatted_size', 'formatted_date', 'is_visible',
#             'uploaded_at'
#         ]
    
#     def get_uploaded_by_info(self, obj):
#         if obj.uploaded_by.teacher:
#             return {
#                 'id': obj.uploaded_by.id,
#                 'name': obj.uploaded_by.teacher.full_name,
#                 'role': 'teacher',
#             }
#         return {
#             'id': obj.uploaded_by.id,
#             'name': obj.uploaded_by.get_full_name(),
#             'role': 'user',
#         }
    
#     def get_formatted_size(self, obj):
#         if obj.file_size < 1024:
#             return f"{obj.file_size} B"
#         elif obj.file_size < 1024 * 1024:
#             return f"{obj.file_size / 1024:.1f} KB"
#         else:
#             return f"{obj.file_size / (1024 * 1024):.1f} MB"
    
#     def get_formatted_date(self, obj):
#         return obj.uploaded_at.strftime('%B %d, %Y')