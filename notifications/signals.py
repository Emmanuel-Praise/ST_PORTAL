# notifications/signals.py
from django.db.models.signals import post_save, pre_save
from django.dispatch import receiver
from django.utils import timezone
from assignments.models import Assignment, AssignmentSubmission
from registrar.models import CourseEnrollment, Student
from .models import StudentNotification

@receiver(post_save, sender=Assignment)
def create_assignment_notifications(sender, instance, created, **kwargs):
    """
    Create notifications for all students when a new assignment is created
    """
    if created and instance.is_published and instance.is_active:
        # Get all students enrolled in this course
        try:
            enrollments = CourseEnrollment.objects.filter(
                course=instance.course,
                is_active=True
            ).select_related('student')
            
            for enrollment in enrollments:
                # Check if notification already exists
                if not StudentNotification.objects.filter(
                    student=enrollment.student,
                    assignment=instance,
                    notification_type='assignment_new'
                ).exists():
                    
                    # Calculate days until due
                    days_left = instance.days_left
                    
                    StudentNotification.objects.create(
                        student=enrollment.student,
                        notification_type='assignment_new',
                        priority=3 if days_left < 3 else 2,  # High priority if less than 3 days
                        title=f"New Assignment: {instance.title}",
                        message=f"A new assignment '{instance.title}' has been posted for {instance.course.code}. Due in {days_left} days.",
                        data={
                            'assignment_id': instance.id,
                            'course_code': instance.course.code,
                            'course_name': instance.course.name,
                            'teacher_name': instance.teacher.full_name,
                            'due_date': instance.due_date.isoformat() if instance.due_date else None,
                            'total_points': instance.total_points,
                        },
                        assignment=instance,
                        action_text="View Assignment",
                        action_url=f"/assignments/{instance.id}/",
                        expires_at=instance.due_date if instance.due_date else None
                    )
        except Exception as e:
            print(f"Error creating assignment notifications: {e}")


@receiver(pre_save, sender=Assignment)
def update_assignment_due_notifications(sender, instance, **kwargs):
    """
    Update due date notifications when assignment due date changes
    """
    try:
        if instance.pk:
            old_instance = Assignment.objects.get(pk=instance.pk)
            if old_instance.due_date != instance.due_date:
                # Update existing notifications with new due date
                notifications = StudentNotification.objects.filter(
                    assignment=instance,
                    notification_type='assignment_due'
                )
                for notification in notifications:
                    notification.expires_at = instance.due_date
                    notification.save(update_fields=['expires_at'])
    except Assignment.DoesNotExist:
        pass
    except Exception as e:
        print(f"Error updating assignment notifications: {e}")


@receiver(post_save, sender=AssignmentSubmission)
def create_submission_notifications(sender, instance, created, **kwargs):
    """
    Create notifications when assignment is submitted or graded
    """
    if created and instance.is_submitted:
        # Create notification for teacher about new submission
        # You can add teacher notifications here if needed
        pass
    elif instance.is_graded and instance.graded_by:
        # Create notification for student about grade
        if not StudentNotification.objects.filter(
            student=instance.student,
            assignment=instance.assignment,
            notification_type='assignment_graded'
        ).exists():
            
            StudentNotification.objects.create(
                student=instance.student,
                notification_type='assignment_graded',
                priority=2,
                title=f"Assignment Graded: {instance.assignment.title}",
                message=f"Your assignment '{instance.assignment.title}' has been graded. You scored {instance.grade or instance.points_awarded}/{instance.assignment.total_points}.",
                data={
                    'assignment_id': instance.assignment.id,
                    'course_code': instance.assignment.course.code,
                    'grade': float(instance.grade) if instance.grade else None,
                    'points_awarded': instance.points_awarded,
                    'total_points': instance.assignment.total_points,
                    'feedback': instance.feedback,
                },
                assignment=instance.assignment,
                action_text="View Grade",
                action_url=f"/assignments/{instance.assignment.id}/submission/",
            )


def create_due_date_reminders():
    """
    Create due date reminders for assignments (call this via cron job)
    """
    try:
        from django.utils import timezone
        from datetime import timedelta
        
        # Get assignments due in the next 24, 12, and 1 hours
        now = timezone.now()
        time_intervals = [
            (now + timedelta(hours=24), '24 hours'),
            (now + timedelta(hours=12), '12 hours'),
            (now + timedelta(hours=1), '1 hour'),
        ]
        
        for due_time, time_text in time_intervals:
            # Find assignments due around this time
            assignments = Assignment.objects.filter(
                is_active=True,
                is_published=True,
                due_date__gte=now,
                due_date__lte=due_time,
            )
            
            for assignment in assignments:
                # Get enrolled students
                enrollments = CourseEnrollment.objects.filter(
                    course=assignment.course,
                    is_active=True
                ).select_related('student')
                
                for enrollment in enrollments:
                    # Check if reminder already sent
                    if not StudentNotification.objects.filter(
                        student=enrollment.student,
                        assignment=assignment,
                        notification_type='assignment_due',
                        created_at__gte=now - timedelta(hours=1)  # Only check recent notifications
                    ).exists():
                        
                        StudentNotification.objects.create(
                            student=enrollment.student,
                            notification_type='assignment_due',
                            priority=4 if time_text == '1 hour' else 3,  # Urgent if 1 hour left
                            title=f"Assignment Due Soon: {assignment.title}",
                            message=f"Assignment '{assignment.title}' is due in {time_text}. Please submit before the deadline.",
                            data={
                                'assignment_id': assignment.id,
                                'course_code': assignment.course.code,
                                'due_date': assignment.due_date.isoformat(),
                                'time_left': time_text,
                            },
                            assignment=assignment,
                            action_text="Submit Now",
                            action_url=f"/assignments/{assignment.id}/submit/",
                            expires_at=assignment.due_date
                        )
    except Exception as e:
        print(f"Error creating due date reminders: {e}")