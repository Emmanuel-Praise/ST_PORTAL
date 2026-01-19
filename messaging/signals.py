from django.db.models.signals import pre_save, post_save
from django.dispatch import receiver
from django.utils import timezone
from datetime import timedelta
from .models import Message, Conversation, Participant


@receiver(pre_save, sender=Message)
def auto_delete_old_messages(sender, instance, **kwargs):
    """Auto-delete messages older than 7 days"""
    if instance.pk:  # Only for updates
        seven_days_ago = timezone.now() - timedelta(days=7)
        
        # Delete messages older than 7 days in this conversation
        old_messages = Message.objects.filter(
            conversation=instance.conversation,
            created_at__lt=seven_days_ago
        )
        old_messages.delete()


@receiver(post_save, sender=Participant)
def handle_block_status(sender, instance, created, **kwargs):
    """Handle user blocking in conversations"""
    if instance.is_blocked and not created:
        # Send a system message when someone is blocked
        from .models import Message
        
        system_message = f"User {instance.user.get_full_name()} has been blocked by {instance.blocked_by.get_full_name()}"
        
        Message.objects.create(
            conversation=instance.conversation,
            sender=instance.blocked_by,
            message_type='text',
            content=system_message
        )
        
        # Update conversation timestamp
        instance.conversation.save()


# Add course chat auto-creation signal (to be implemented when you have courses)
# @receiver(post_save, sender='registrar.StudentCourseEnrollment')
# def create_course_chat(sender, instance, created, **kwargs):
#     if created:
#         # Auto-create or add student to course chat
#         pass