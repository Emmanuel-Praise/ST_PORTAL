# # course_chat/signals.py - UPDATED
# from django.db.models.signals import post_save
# from django.dispatch import receiver
# from django.utils import timezone
# from registrar.models import Course, CourseEnrollment
# from django.contrib.auth import get_user_model
# from .models import CourseChat
# from messaging.models import Conversation, Participant

# User = get_user_model()

# @receiver(post_save, sender=Course)
# def create_course_chat(sender, instance, created, **kwargs):
#     """Automatically create course chat when a course is created"""
#     if created:
#         try:
#             # Get teacher user account
#             teacher_user = User.objects.filter(
#                 teacher=instance.teacher
#             ).first()
            
#             if teacher_user:
#                 # Create conversation first
#                 conversation = Conversation.objects.create(
#                     conversation_type='course'
#                 )
                
#                 # Create course chat
#                 course_chat = CourseChat.objects.create(
#                     course=instance,
#                     teacher=teacher_user,
#                     conversation=conversation
#                 )
                
#                 print(f"✅ Course chat created for {instance.code}")
                
#         except Exception as e:
#             print(f"❌ Error creating course chat: {e}")


# @receiver(post_save, sender=CourseEnrollment)
# def add_student_to_course_chat(sender, instance, created, **kwargs):
#     """Add student to course chat when enrolled"""
#     if created and instance.is_active and instance.student.user_account:
#         try:
#             course_chat = CourseChat.objects.get(course=instance.course)
            
#             # Add student as participant
#             Participant.objects.get_or_create(
#                 conversation=course_chat.conversation,
#                 user=instance.student.user_account
#             )
            
#             print(f"✅ Added {instance.student.matricule} to course chat")
            
#         except CourseChat.DoesNotExist:
#             print(f"⚠️ Course chat not found for {instance.course.code}")
#         except Exception as e:
#             print(f"❌ Error adding student to course chat: {e}")


# @receiver(post_save, sender=CourseChat)
# def add_teacher_as_admin(sender, instance, created, **kwargs):
#     """Ensure teacher is added as admin when course chat is created"""
#     if created:
#         try:
#             Participant.objects.get_or_create(
#                 conversation=instance.conversation,
#                 user=instance.teacher,
#                 defaults={'is_admin': True}
#             )
#             print(f"✅ Added teacher {instance.teacher} as admin")
#         except Exception as e:
#             print(f"❌ Error adding teacher as admin: {e}")