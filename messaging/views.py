from rest_framework import viewsets, status, permissions
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.views import APIView
from django.shortcuts import get_object_or_404
from django.contrib.auth import get_user_model
from django.db import transaction
from django.db.models import Q
from django.utils import timezone
import uuid
from django.db.models import Max, F
from django.db.models.functions import Coalesce
from rest_framework.permissions import IsAuthenticated

from accounts import serializers

from .models import (
    Conversation, PrivateChat, Group, CourseChat,
    Participant, Message, MessageReadReceipt
)
from .serializers import (
    ConversationSerializer, PrivateChatSerializer, GroupSerializer,
    MessageSerializer, CreatePrivateChatSerializer, 
    CreateGroupSerializer, JoinGroupSerializer, UserSerializer
)
from .permissions import IsParticipant, IsGroupAdmin

User = get_user_model()


from django.db.models import Q, Max



from .models import (
    Conversation, PrivateChat, Group, CourseChat,
    Participant, Message, MessageReadReceipt
)
from .serializers import (
    ConversationSerializer, PrivateChatSerializer, GroupSerializer,
    MessageSerializer, CreatePrivateChatSerializer, 
    CreateGroupSerializer, JoinGroupSerializer, UserSerializer
)




class ConversationViewSet(viewsets.ModelViewSet):
    serializer_class = ConversationSerializer
    permission_classes = [IsAuthenticated, IsParticipant]

    def get_paginated_response(self, data):
        if self.action == 'messages':
            # Return non-paginated response for messages
            return Response(data)
        return super().get_paginated_response(data)
    
    def get_queryset(self):
        # Get conversations where user is a participant
        user_conversations = Conversation.objects.filter(
            participants__user=self.request.user,
            is_active=True
        ).prefetch_related('participants', 'messages').distinct()
        
        # Filter by type if provided
        conversation_type = self.request.query_params.get('type')
        if conversation_type:
            user_conversations = user_conversations.filter(conversation_type=conversation_type)
        
        # Order by last message time or updated_at
        user_conversations = user_conversations.annotate(
            last_message_time=Max('messages__created_at')
        ).order_by(
            '-last_message_time', '-updated_at'
        )
        
        return user_conversations
    
# In messaging/views.py - Update the messages method in ConversationViewSet
    @action(detail=True, methods=['get'])
    def messages(self, request, pk=None):
        conversation = self.get_object()
        messages = conversation.messages.filter(is_deleted=False).order_by('created_at')
        
        # DON'T mark as read here anymore - only when explicitly requested
        # We'll remove the auto-read logic
        
        page = self.paginate_queryset(messages)
        if page is not None:
            serializer = MessageSerializer(page, many=True, context={'request': request})
            return self.get_paginated_response(serializer.data)
        
        serializer = MessageSerializer(messages, many=True, context={'request': request})
        return Response(serializer.data)


    @action(detail=True, methods=['post'])
    def mark_as_read(self, request, pk=None):
        conversation = self.get_object()
        participant = get_object_or_404(
            Participant, 
            conversation=conversation,
            user=request.user
        )
        
        participant.last_read_at = timezone.now()
        participant.save()
        
        # Create read receipts for all messages
        messages = conversation.messages.filter(is_deleted=False)
        for message in messages:
            MessageReadReceipt.objects.get_or_create(
                message=message,
                user=request.user
            )
        
        return Response({'status': 'marked as read'})

    @action(detail=True, methods=['post'])
    def leave(self, request, pk=None):
        """Leave a conversation/group"""
        conversation = self.get_object()
        
        try:
            # Find the participant for current user
            participant = Participant.objects.get(
                conversation=conversation,
                user=request.user
            )
            
            # If user is admin of a group and it's the only admin, don't allow leaving
            if (conversation.conversation_type == 'group' and 
                participant.is_admin and 
                Participant.objects.filter(conversation=conversation, is_admin=True).count() == 1):
                return Response(
                    {'error': 'You are the only admin. Promote someone else to admin first or delete the group.'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # Remove participant
            participant.delete()
            
            return Response(
                {'message': 'Successfully left the conversation'},
                status=status.HTTP_200_OK
            )
            
        except Participant.DoesNotExist:
            return Response(
                {'error': 'You are not a participant in this conversation'},
                status=status.HTTP_400_BAD_REQUEST
            )

    @action(detail=True, methods=['delete'])
    def remove_participant(self, request, pk=None, user_id=None):
        """Remove a participant from conversation (admin only)"""
        conversation = self.get_object()
        
        # Check if current user is admin
        try:
            current_participant = Participant.objects.get(
                conversation=conversation,
                user=request.user
            )
            if not current_participant.is_admin:
                return Response(
                    {'error': 'Only admin can remove members'},
                    status=status.HTTP_403_FORBIDDEN
                )
        except Participant.DoesNotExist:
            return Response(
                {'error': 'You are not a participant in this conversation'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Get user to remove
        try:
            user_to_remove = User.objects.get(id=user_id)
        except User.DoesNotExist:
            return Response(
                {'error': 'User not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Check if user to remove is the current user (should use leave instead)
        if user_to_remove == request.user:
            return Response(
                {'error': 'Use the leave endpoint to remove yourself'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Remove participant
        try:
            participant_to_remove = Participant.objects.get(
                conversation=conversation,
                user=user_to_remove
            )
            
            # Don't allow removing the last admin
            if (participant_to_remove.is_admin and 
                Participant.objects.filter(conversation=conversation, is_admin=True).count() == 1):
                return Response(
                    {'error': 'Cannot remove the only admin. Promote someone else to admin first.'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            participant_to_remove.delete()
            
            return Response(
                {'message': f'Successfully removed {user_to_remove.username} from conversation'},
                status=status.HTTP_200_OK
            )
            
        except Participant.DoesNotExist:
            return Response(
                {'error': 'User is not a participant in this conversation'},
                status=status.HTTP_400_BAD_REQUEST
            )    



class PrivateChatViewSet(viewsets.ModelViewSet):
    serializer_class = PrivateChatSerializer
    permission_classes = [IsAuthenticated]
    
    def get_queryset(self):
        return PrivateChat.objects.filter(
            Q(user1=self.request.user) | Q(user2=self.request.user)
        ).select_related('conversation').prefetch_related('conversation__messages')
    
    @action(detail=False, methods=['post'])
    def start_chat(self, request):
        serializer = CreatePrivateChatSerializer(data=request.data, context={'request': request})
        if serializer.is_valid():
            other_user_id = serializer.validated_data['other_user_id']
            
            try:
                other_user = User.objects.get(id=other_user_id)
            except User.DoesNotExist:
                return Response(
                    {'error': 'User not found'},
                    status=status.HTTP_404_NOT_FOUND
                )
            
            # Check if chat already exists
            existing_chat = PrivateChat.objects.filter(
                Q(user1=request.user, user2=other_user) |
                Q(user1=other_user, user2=request.user)
            ).first()
            
            if existing_chat:
                # Return the existing chat with conversation_id
                chat_data = PrivateChatSerializer(existing_chat, context={'request': request}).data
                return Response(
                    chat_data,
                    status=status.HTTP_200_OK
                )
            
            # Create new private chat
            try:
                with transaction.atomic():
                    # Create conversation
                    conversation = Conversation.objects.create(conversation_type='private')
                    
                    # Create private chat
                    private_chat = PrivateChat.objects.create(
                        conversation=conversation,
                        user1=request.user,
                        user2=other_user
                    )
                    
                    # Add participants
                    Participant.objects.create(
                        conversation=conversation,
                        user=request.user,
                        is_admin=True
                    )
                    Participant.objects.create(
                        conversation=conversation,
                        user=other_user,
                        is_admin=True
                    )
                
                # Return the created chat
                chat_data = PrivateChatSerializer(private_chat, context={'request': request}).data
                return Response(
                    chat_data,
                    status=status.HTTP_201_CREATED
                )
                
            except Exception as e:
                print(f"❌ Error creating private chat: {e}")
                return Response(
                    {'error': f'Failed to create chat: {str(e)}'},
                    status=status.HTTP_500_INTERNAL_SERVER_ERROR
                )
        
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=['post'])
    def block(self, request, pk=None):
        private_chat = self.get_object()
        
        if request.user not in [private_chat.user1, private_chat.user2]:
            return Response(
                {'error': 'Not a participant'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        other_user = private_chat.user2 if private_chat.user1 == request.user else private_chat.user1
        
        # Block the user
        participant = Participant.objects.get(
            conversation=private_chat.conversation,
            user=other_user
        )
        participant.is_blocked = True
        participant.blocked_by = request.user
        participant.blocked_at = timezone.now()
        participant.save()
        
        return Response({'status': 'user blocked'})



# In views.py - Update the GroupViewSet create method:

class GroupViewSet(viewsets.ModelViewSet):
    serializer_class = GroupSerializer
    permission_classes = [IsAuthenticated]
    
    def get_queryset(self):
        # Get groups where user is a participant
        user_groups = Group.objects.filter(
            conversation__participants__user=self.request.user
        ).select_related('conversation', 'creator').distinct()
        return user_groups
    
    def get_object(self):
        # Override to get by conversation ID or group ID
        lookup_url_kwarg = self.lookup_url_kwarg or self.lookup_field
        
        if lookup_url_kwarg in self.kwargs:
            # Check if it's a UUID (conversation ID) or integer (group ID)
            value = self.kwargs[lookup_url_kwarg]
            
            try:
                # Try to get by conversation ID (UUID)
                return Group.objects.get(conversation__id=value)
            except (Group.DoesNotExist, ValueError):
                try:
                    # Try to get by group ID (integer)
                    return Group.objects.get(id=value)
                except (Group.DoesNotExist, ValueError):
                    pass
        
        return super().get_object()

    def partial_update(self, request, *args, **kwargs):
        """Update group information"""
        group = self.get_object()
        
        # Check if user is admin (creator)
        if group.creator != request.user:
            return Response(
                {'error': 'Only group admin can update group info'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        name = request.data.get('name')
        description = request.data.get('description')
        
        if name:
            group.name = name
        if description is not None:
            group.description = description
        
        group.save()
        
        return Response(
            GroupSerializer(group, context={'request': request}).data,
            status=status.HTTP_200_OK
        )

    def create(self, request):
        serializer = CreateGroupSerializer(data=request.data, context={'request': request})
        if serializer.is_valid():
            with transaction.atomic():
                # Create conversation
                conversation = Conversation.objects.create(conversation_type='group')
                
                # Create group
                group = Group.objects.create(
                    conversation=conversation,
                    name=serializer.validated_data['name'],
                    description=serializer.validated_data.get('description', ''),
                    avatar=serializer.validated_data.get('avatar'),
                    is_public=serializer.validated_data.get('is_public', False),
                    creator=request.user
                )
                
                # Add creator as admin participant
                Participant.objects.create(
                    conversation=conversation,
                    user=request.user,
                    is_admin=True
                )
                
                # Add other members
                member_ids = serializer.validated_data.get('member_ids', [])
                if member_ids:
                    members = User.objects.filter(id__in=member_ids)
                    for member in members:
                        # Check if not already a participant (to avoid duplicate for creator)
                        if member != request.user:
                            Participant.objects.create(
                                conversation=conversation,
                                user=member,
                                is_admin=False
                            )
                
                # Return the created group data
                group_data = GroupSerializer(group, context={'request': request}).data
                
                # Also include conversation info for the Flutter app
                response_data = {
                    **group_data,
                    'conversation_id': str(conversation.id),
                    'participants': [request.user.id] + list(member_ids),
                    'creator_info': {
                        'id': request.user.id,
                        'name': request.user.get_full_name() or request.user.username,
                        'username': request.user.username,
                    }
                }
            
            return Response(
                response_data,
                status=status.HTTP_201_CREATED
            )
        
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
    
    @action(detail=True, methods=['patch'])
    def update_info(self, request, pk=None):
        """Update group name and description"""
        group = self.get_object()
        
        # Check if user is admin (creator)
        if group.creator != request.user:
            return Response(
                {'error': 'Only group admin can update group info'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        name = request.data.get('name')
        description = request.data.get('description')
        
        if name:
            group.name = name
        if description is not None:
            group.description = description
        
        group.save()
        
        return Response(
            GroupSerializer(group, context={'request': request}).data,
            status=status.HTTP_200_OK
        )
    
    @action(detail=True, methods=['post'])
    def update_avatar(self, request, pk=None):
        """Update group avatar"""
        group = self.get_object()
        
        # Check if user is admin (creator)
        if group.creator != request.user:
            return Response(
                {'error': 'Only group admin can update group avatar'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        avatar = request.FILES.get('avatar')
        
        if not avatar:
            return Response(
                {'error': 'No avatar file provided'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Delete old avatar if exists
        if group.avatar:
            group.avatar.delete(save=False)
        
        group.avatar = avatar
        group.save()
        
        return Response(
            {
                'avatar_url': group.avatar.url if group.avatar else None,
                'message': 'Avatar updated successfully'
            },
            status=status.HTTP_200_OK
        )
    
    @action(detail=True, methods=['post'])
    def add_members(self, request, pk=None):
        """Add multiple members to group"""
        group = self.get_object()
        
        # Check if user is admin (creator)
        if group.creator != request.user:
            return Response(
                {'error': 'Only group admin can add members'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        member_ids = request.data.get('member_ids', [])
        
        if not member_ids:
            return Response(
                {'error': 'No member IDs provided'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        try:
            members = User.objects.filter(id__in=member_ids)
            
            with transaction.atomic():
                for member in members:
                    # Check if not already a participant
                    if not Participant.objects.filter(
                        conversation=group.conversation,
                        user=member
                    ).exists():
                        Participant.objects.create(
                            conversation=group.conversation,
                            user=member,
                            is_admin=False
                        )
            
            return Response(
                {'message': f'Added {len(members)} members to group'},
                status=status.HTTP_200_OK
            )
            
        except Exception as e:
            return Response(
                {'error': f'Failed to add members: {str(e)}'},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
    
    @action(detail=True, methods=['get'])
    def participants(self, request, pk=None):
        """Get group participants"""
        group = self.get_object()
        
        participants = Participant.objects.filter(
            conversation=group.conversation
        ).select_related('user')
        
        # Serialize participants
        participant_data = []
        for participant in participants:
            user = participant.user
            participant_data.append({
                'id': user.id,
                'user': {
                    'id': user.id,
                    'username': user.username,
                    'first_name': user.first_name,
                    'last_name': user.last_name,
                    'full_name': f'{user.first_name} {user.last_name}'.strip(),
                    'email': user.email,
                    'user_type': user.role,  # Use role field from your model
                    'matric': user.matric,
                    'dean_id': user.dean_id,
                    'staff_id': user.staff_id,
                    'profile_picture': user.profile_picture.url if user.profile_picture else None,
                },
                'is_admin': participant.is_admin,
                'joined_at': participant.joined_at,
            })
        
        return Response({
            'count': participants.count(),
            'participants': participant_data
        })

    # messaging/views.py - Add debug endpoint

    @action(detail=True, methods=['post'])
    def debug_group_info(request, group_id):
        """Debug endpoint to check group structure"""
        try:
            # Try different ways to get the group
            groups = Group.objects.filter(
                Q(id=group_id) | Q(conversation__id=group_id)
            )
            
            if not groups.exists():
                return Response(
                    {'error': 'Group not found'},
                    status=status.HTTP_404_NOT_FOUND
                )
            
            group = groups.first()
            
            data = {
                'group_id': group.id,
                'conversation_id': str(group.conversation.id),
                'name': group.name,
                'description': group.description,
                'code': group.code,
                'creator_id': group.creator.id,
                'creator_name': group.creator.get_full_name(),
                'is_admin': group.creator == request.user,
                'participants_count': group.conversation.participants.count(),
                'available_endpoints': {
                    'update': f'/api/messaging/groups/{group.id}/',
                    'update_patch': f'/api/messaging/groups/{group.id}/',
                    'participants': f'/api/messaging/groups/{group.id}/participants/',
                    'update_avatar': f'/api/messaging/groups/{group.id}/update_avatar/',
                }
            }
            
            return Response(data)
            
        except Exception as e:
            return Response(
                {'error': str(e)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

    @action(detail=True, methods=['post'])
    def remove_member(self, request, pk=None):
        """Remove a member from group"""
        group = self.get_object()
        
        # Check if user is admin (creator)
        if group.creator != request.user:
            return Response(
                {'error': 'Only group admin can remove members'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        member_id = request.data.get('member_id')
        
        if not member_id:
            return Response(
                {'error': 'No member ID provided'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        try:
            member = User.objects.get(id=member_id)
            
            # Don't allow removing the creator
            if member == request.user:
                return Response(
                    {'error': 'Cannot remove yourself as admin'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # Remove participant
            participant = Participant.objects.filter(
                conversation=group.conversation,
                user=member
            ).first()
            
            if participant:
                participant.delete()
                return Response(
                    {'message': f'Removed {member.username} from group'},
                    status=status.HTTP_200_OK
                )
            else:
                return Response(
                    {'error': 'User is not a member of this group'},
                    status=status.HTTP_404_NOT_FOUND
                )
                
        except User.DoesNotExist:
            return Response(
                {'error': 'User not found'},
                status=status.HTTP_404_NOT_FOUND
            )

    # messaging/views.py - Add this method to GroupViewSet
    # messaging/views.py - Update join_group method
    @action(detail=False, methods=['post'])
    def join_group(self, request):
        """Join a group using group code"""
        serializer = JoinGroupSerializer(data=request.data)
        
        if not serializer.is_valid():
            return Response(
                serializer.errors,
                status=status.HTTP_400_BAD_REQUEST
            )
        
        code = serializer.validated_data['code'].upper()
        
        try:
            # Find group by code
            group = Group.objects.get(code=code)
            
            # Check if user is already a participant
            if Participant.objects.filter(
                conversation=group.conversation,
                user=request.user
            ).exists():
                return Response(
                    {'error': 'You are already a member of this group'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # Check if group allows joining by code
            if not group.allow_join_by_code:
                return Response(
                    {'error': 'This group does not allow joining by code'},
                    status=status.HTTP_403_FORBIDDEN
                )
            
            # Check if group is public
            if not group.is_public:
                return Response(
                    {'error': 'This group is private. You need an invitation.'},
                    status=status.HTTP_403_FORBIDDEN
                )
            
            # Add user as participant
            Participant.objects.create(
                conversation=group.conversation,
                user=request.user,
                is_admin=False
            )
            
            # Return group data
            group_data = GroupSerializer(group, context={'request': request}).data
            conversation_data = ConversationSerializer(
                group.conversation, 
                context={'request': request}
            ).data
            
            return Response({
                **group_data,
                'conversation': conversation_data,
                'message': 'Successfully joined group'
            }, status=status.HTTP_200_OK)
            
        except Group.DoesNotExist:
            return Response(
                {'error': f'Group with code "{code}" not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        except Exception as e:
            print(f'❌ Error joining group: {e}')
            return Response(
                {'error': 'An unexpected error occurred. Please try again.'},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
        # messaging/views.py - Update GroupViewSet partial_update method
    def partial_update(self, request, *args, **kwargs):
        """Update group information"""
        group = self.get_object()
        
        # Check if user is admin (creator)
        if group.creator != request.user:
            return Response(
                {'error': 'Only group admin can update group info'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        name = request.data.get('name')
        description = request.data.get('description')
        is_public = request.data.get('is_public')
        allow_join_by_code = request.data.get('allow_join_by_code')
        
        if name:
            group.name = name
        if description is not None:
            group.description = description
        if is_public is not None:
            group.is_public = is_public
        if allow_join_by_code is not None:
            group.allow_join_by_code = allow_join_by_code
        
        group.save()
        
        return Response(
            GroupSerializer(group, context={'request': request}).data,
            status=status.HTTP_200_OK
        )


class MessageViewSet(viewsets.ModelViewSet):
    serializer_class = MessageSerializer
    permission_classes = [IsAuthenticated]
    
    def get_queryset(self):
        conversation_id = self.request.query_params.get('conversation')
        if conversation_id:
            try:
                conversation = Conversation.objects.get(id=conversation_id)
                # Check if user is participant
                if not Participant.objects.filter(
                    conversation=conversation,
                    user=self.request.user
                ).exists():
                    return Message.objects.none()
                
                return Message.objects.filter(
                    conversation=conversation,
                    is_deleted=False
                ).order_by('created_at')
            except (Conversation.DoesNotExist, ValueError):
                return Message.objects.none()
        return Message.objects.none()


    def create(self, request, *args, **kwargs):
        print(f"\n📨 MESSAGE CREATION REQUEST")
        print(f"User: {request.user} (ID: {request.user.id})")
        print(f"Data: {request.data}")
        
        # Make a copy of request data to avoid mutating original
        data = request.data.copy()
        
        # Check if conversation is in the expected format
        conversation_data = data.get('conversation')
        print(f"🔍 Raw conversation data: {conversation_data} (Type: {type(conversation_data)})")
        
        # If it looks like "Private - UUID", extract just the UUID
        if isinstance(conversation_data, str) and ' - ' in conversation_data:
            parts = conversation_data.split(' - ')
            if len(parts) == 2:
                # Extract the UUID part
                data['conversation'] = parts[1]
                print(f"✅ Extracted UUID from string: {data['conversation']}")
        
        # Add request to serializer context
        serializer = self.get_serializer(data=data, context={'request': request})
        
        if not serializer.is_valid():
            print(f"❌ Serializer errors: {serializer.errors}")
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
        
        # Get conversation from validated data
        conversation_id = serializer.validated_data.get('conversation')
        print(f"✅ Validated conversation ID: {conversation_id}")
        
        try:
            conversation = Conversation.objects.get(id=conversation_id)
            print(f"✅ Found conversation: {conversation.id}")
        except (ValueError, Conversation.DoesNotExist) as e:
            print(f"❌ Conversation error: {e}")
            return Response(
                {'error': f'Conversation not found: {conversation_id}'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Check if user is participant
        if not Participant.objects.filter(
            conversation=conversation,
            user=request.user
        ).exists():
            print(f"❌ User not participant in conversation")
            return Response(
                {'error': 'You are not a participant in this conversation'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Create message
        try:
            message = Message.objects.create(
                conversation=conversation,
                sender=request.user,
                content=serializer.validated_data.get('content'),
                message_type=serializer.validated_data.get('message_type', 'text')
            )
            
            print(f"✅ Message created successfully: {message.id}")
            
            return Response(
                MessageSerializer(message, context={'request': request}).data,
                status=status.HTTP_201_CREATED
            )
        except Exception as e:
            print(f"❌ Error creating message: {e}")
            return Response(
                {'error': 'Failed to create message'},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
        

        # In messaging/views.py - Add this to MessageViewSet
    @action(detail=True, methods=['post'])
    def mark_as_read(self, request, pk=None):
        """Mark a specific message as read by the current user"""
        message = self.get_object()
        
        # Check if user is participant in the conversation
        if not Participant.objects.filter(
            conversation=message.conversation,
            user=request.user
        ).exists():
            return Response(
                {'error': 'Not a participant'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Create read receipt
        MessageReadReceipt.objects.get_or_create(
            message=message,
            user=request.user
        )
        
        return Response({'status': 'message marked as read'}) 
      
    @action(detail=True, methods=['delete'])
    def delete_for_everyone(self, request, pk=None):
        message = self.get_object()
        
        # Only sender can delete for everyone
        if message.sender != request.user:
            return Response(
                {'error': 'Only sender can delete for everyone'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        message.delete_message(request.user)
        return Response({'status': 'message deleted for everyone'})


    

class UserSearchView(APIView):
    permission_classes = [IsAuthenticated]
    
    def get(self, request):
        query = request.query_params.get('q', '').strip()
        
        if not query:
            return Response([])
        
        # Get User model
        User = get_user_model()
        
        # Search by matric number (exact match or contains)
        # Also search by name, username, etc.
        users = User.objects.filter(
            Q(matric__icontains=query) |
            Q(dean_id__icontains=query) |
            Q(staff_id__icontains=query) |
            Q(first_name__icontains=query) |
            Q(last_name__icontains=query) |
            Q(username__icontains=query) |
            Q(email__icontains=query)
        ).exclude(id=request.user.id)[:50]
        
        serializer = UserSerializer(users, many=True)
        return Response(serializer.data)
    

# In messaging/views.py, add:
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.contrib.auth.decorators import login_required

@csrf_exempt
@login_required
def debug_conversations(request):
    """Debug endpoint to see conversation structure"""
    from .models import Conversation, Participant
    
    if not request.user.is_authenticated:
        return JsonResponse({'error': 'Not authenticated'}, status=401)
    
    conversations = Conversation.objects.filter(
        participants__user=request.user,
        is_active=True
    )
    
    data = []
    for conv in conversations:
        conv_data = {
            'id': str(conv.id),  # UUID
            'conversation_type': conv.conversation_type,
            'created_at': conv.created_at,
            'updated_at': conv.updated_at,
        }
        
        # Add participants
        participants = []
        for p in conv.participants.all():
            participants.append({
                'id': p.user.id,
                'username': p.user.username,
                'first_name': p.user.first_name,
                'last_name': p.user.last_name,
            })
        conv_data['participants'] = participants
        
        data.append(conv_data)
    
    return JsonResponse(data, safe=False)


# messaging/views.py - Add this view
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt

@csrf_exempt
def list_user_conversations(request):
    """List all conversations for the current user"""
    if not request.user.is_authenticated:
        return JsonResponse({'error': 'Not authenticated'}, status=401)
    
    from .models import Conversation, Participant
    from .serializers import ConversationSerializer
    
    conversations = Conversation.objects.filter(
        participants__user=request.user,
        is_active=True
    )
    
    data = []
    for conv in conversations:
        # Get participant count
        participant_count = Participant.objects.filter(conversation=conv).count()
        
        # Get last message
        last_msg = conv.messages.filter(is_deleted=False).order_by('-created_at').first()
        
        data.append({
            'id': str(conv.id),  # UUID
            'conversation_type': conv.conversation_type,
            'created_at': conv.created_at,
            'updated_at': conv.updated_at,
            'participant_count': participant_count,
            'last_message': last_msg.content if last_msg else None,
            'last_message_time': last_msg.created_at if last_msg else None,
        })
    
    return JsonResponse({'conversations': data}, safe=False)





# Add this to your messaging/views.py
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt

@csrf_exempt
def test_conversations(request):
    """Test endpoint to check conversations structure"""
    if not request.user.is_authenticated:
        return JsonResponse({'error': 'Not authenticated'}, status=401)
    
    # Get all conversations for the user
    conversations = Conversation.objects.filter(
        participants__user=request.user,
        is_active=True
    )
    
    data = []
    for conv in conversations:
        conv_data = {
            'id': str(conv.id),  # UUID
            'conversation_type': conv.conversation_type,
            'created_at': conv.created_at,
            'updated_at': conv.updated_at,
        }
        
        # Add participants
        participants = []
        for p in conv.participants.all():
            participants.append({
                'id': p.user.id,
                'username': p.user.username,
                'first_name': p.user.first_name,
                'last_name': p.user.last_name,
            })
        conv_data['participants'] = participants
        
        # Check if it's a private chat
        try:
            private_chat = conv.private_chat
            conv_data['private_chat'] = {
                'id': private_chat.id,  # Numeric ID
                'user1_id': private_chat.user1.id,
                'user2_id': private_chat.user2.id,
            }
            conv_data['has_private_chat'] = True
        except PrivateChat.DoesNotExist:
            conv_data['has_private_chat'] = False
        
        # Check if it's a group
        try:
            group = conv.group_info
            conv_data['group'] = {
                'id': group.id,
                'name': group.name,
                'code': group.code,
            }
            conv_data['has_group'] = True
        except Group.DoesNotExist:
            conv_data['has_group'] = False
        
        data.append(conv_data)
    
    return JsonResponse({
        'user_id': request.user.id,
        'username': request.user.username,
        'conversations_count': len(data),
        'conversations': data
    })



# messaging/views.py - add a debug endpoint
from rest_framework.decorators import api_view
from rest_framework.response import Response

@api_view(['GET'])

def raw_conversations(request):
    permission_classes = [IsAuthenticated]
    """Return conversations without pagination for debugging"""
    from .models import Conversation, Participant
    from .serializers import ConversationSerializer
    
    conversations = Conversation.objects.filter(
        participants__user=request.user,
        is_active=True
    )
    
    serializer = ConversationSerializer(conversations, many=True, context={'request': request})
    
    # Return as a simple list
    return Response(serializer.data)



# In views.py - Add a new view for marking messages as read
class MarkMessageAsReadView(APIView):
    permission_classes = [IsAuthenticated]
    
    def post(self, request, message_id):
        try:
            message = Message.objects.get(id=message_id)
        except Message.DoesNotExist:
            return Response(
                {'error': 'Message not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Check if user is a participant in the conversation
        if not Participant.objects.filter(
            conversation=message.conversation,
            user=request.user
        ).exists():
            return Response(
                {'error': 'Not a participant in this conversation'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # User can only mark messages as read if they are NOT the sender
        if message.sender == request.user:
            return Response(
                {'error': 'Cannot mark your own messages as read'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Create read receipt
        read_receipt, created = MessageReadReceipt.objects.get_or_create(
            message=message,
            user=request.user
        )
        
        if created:
            print(f"✅ User {request.user.username} read message {message_id}")
        
        return Response({
            'status': 'marked as read',
            'message_id': message_id,
            'user_id': request.user.id,
            'created': created
        })
    
# messaging/views.py - Add this view
class ContactListView(APIView):
    permission_classes = [IsAuthenticated]
    
    def get(self, request):
        """Get all contacts for the current user"""
        try:
            # Get all conversations where user is participant
            conversations = Conversation.objects.filter(
                participants__user=request.user,
                conversation_type='private',
                is_active=True
            )
            
            # Get all unique contact IDs from private chats
            contact_ids = set()
            for conv in conversations:
                participants = conv.participants.exclude(user=request.user)
                contact_ids.update([p.user.id for p in participants])
            
            # Get user objects for these contacts
            contacts = User.objects.filter(id__in=contact_ids)
            
            # Serialize with full user info
            serializer = UserSerializer(contacts, many=True)
            
            return Response({
                'contacts': serializer.data,
                'count': len(serializer.data)
            })
            
        except Exception as e:
            print(f'Error getting contacts: {e}')
            return Response(
                {'error': 'Failed to load contacts'},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )