from rest_framework import permissions
from .models import Participant

class IsParticipant(permissions.BasePermission):
    def has_object_permission(self, request, view, obj):
        # Check if user is participant in conversation
        if hasattr(obj, 'conversation'):
            return Participant.objects.filter(
                conversation=obj.conversation,
                user=request.user
            ).exists()
        
        # For conversation object directly
        if hasattr(obj, 'participants'):
            return obj.participants.filter(user=request.user).exists()
        
        return False


class IsGroupAdmin(permissions.BasePermission):
    def has_object_permission(self, request, view, obj):
        # Check if user is admin in group
        if hasattr(obj, 'conversation'):
            return Participant.objects.filter(
                conversation=obj.conversation,
                user=request.user,
                is_admin=True
            ).exists()
        return False


class IsMessageSender(permissions.BasePermission):
    def has_object_permission(self, request, view, obj):
        # Check if user is the sender of the message
        return obj.sender == request.user