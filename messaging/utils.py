from django.utils.crypto import get_random_string
from django.contrib.auth import get_user_model
from django.db.models import Q

# ⚠️ Avoid calling get_user_model() at import time if not necessary
# User = get_user_model()


def generate_group_code(user):
    """Generate human-readable group code"""
    first_initial = user.first_name[0].upper() if user.first_name else 'U'
    last_initial = user.last_name[0].upper() if user.last_name else 'S'

    random_part = get_random_string(4, 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789')
    return f"GRP-{first_initial}{last_initial}{random_part}"


def get_user_display_name(user):
    """Get user's display name"""
    if user.first_name and user.last_name:
        return f"{user.first_name} {user.last_name}"
    return user.username


def can_user_message(sender, receiver):
    """Check if sender can message receiver"""
    # Ensure the user model has messaging_privacy
    if getattr(receiver, "messaging_privacy", None) == "nobody":
        return False
    elif getattr(receiver, "messaging_privacy", None) == "contacts":
        from .models import PrivateChat
        return PrivateChat.objects.filter(
            Q(user1=sender, user2=receiver) | Q(user1=receiver, user2=sender)
        ).exists()
    return True


def format_file_size(bytes_size):
    """Convert bytes to human readable size"""
    for unit in ["B", "KB", "MB", "GB"]:
        if bytes_size < 1024.0:
            return f"{bytes_size:.2f} {unit}"
        bytes_size /= 1024.0
    return f"{bytes_size:.2f} TB"