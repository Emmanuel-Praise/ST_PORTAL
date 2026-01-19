# catuc_ai/views.py
from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from django.utils import timezone
from .models import AIConversation, AIMessage
from .serializers import (
    AIConversationSerializer, 
    AIConversationListSerializer,
    AIMessageSerializer,
    ChatRequestSerializer
)
from .ai_service import OpenRouterService
import logging

logger = logging.getLogger(__name__)


class AIConversationViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated]
    pagination_class = None  # Disable pagination to return plain list
    
    def get_queryset(self):
        # Only return conversations for the current user
        return AIConversation.objects.filter(user=self.request.user)
    
    def get_serializer_class(self):
        if self.action == 'list':
            return AIConversationListSerializer
        return AIConversationSerializer
    
    def perform_create(self, serializer):
        serializer.save(user=self.request.user)
    
    @action(detail=False, methods=['post'])
    def send_message(self, request):
        """Send a message and get AI response"""
        serializer = ChatRequestSerializer(data=request.data)
        
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
        
        data = serializer.validated_data
        conversation_id = data.get('conversation_id')
        message_content = data['message']
        ai_type = data['ai_type']
        conversation_title = data.get('conversation_title', 'New Conversation')
        
        try:
            # Get or create conversation
            if conversation_id:
                try:
                    conversation = AIConversation.objects.get(
                        id=conversation_id,
                        user=request.user
                    )
                except AIConversation.DoesNotExist:
                    return Response(
                        {'error': 'Conversation not found'},
                        status=status.HTTP_404_NOT_FOUND
                    )
            else:
                # Create new conversation
                conversation = AIConversation.objects.create(
                    user=request.user,
                    ai_type=ai_type,
                    title=conversation_title
                )
            
            # Save user message
            user_message = AIMessage.objects.create(
                conversation=conversation,
                role='user',
                content=message_content
            )
            
            # Get conversation history
            messages = conversation.messages.all()
            history = [
                {
                    'role': msg.role,
                    'content': msg.content
                }
                for msg in messages
            ]
            
            # Get AI response
            ai_service = OpenRouterService()
            ai_response = ai_service.send_message(
                messages=history,
                ai_type=ai_type
            )
            
            if ai_response['success']:
                # Save AI response
                assistant_message = AIMessage.objects.create(
                    conversation=conversation,
                    role='assistant',
                    content=ai_response['content'],
                    tokens_used=ai_response.get('tokens_used', 0)
                )
                
                # Update conversation timestamp
                conversation.updated_at = timezone.now()
                conversation.save()
                
                return Response({
                    'success': True,
                    'conversation_id': conversation.id,
                    'user_message': AIMessageSerializer(user_message).data,
                    'assistant_message': AIMessageSerializer(assistant_message).data,
                    'conversation': AIConversationSerializer(conversation).data
                }, status=status.HTTP_200_OK)
            else:
                return Response({
                    'success': False,
                    'error': ai_response.get('error', 'Failed to get AI response')
                }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
                
        except Exception as e:
            logger.error(f"Error in send_message: {str(e)}")
            return Response({
                'success': False,
                'error': str(e)
            }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
    
    @action(detail=True, methods=['delete'])
    def delete_conversation(self, request, pk=None):
        """Delete a specific conversation"""
        try:
            conversation = self.get_object()
            conversation.delete()
            return Response({
                'success': True,
                'message': 'Conversation deleted successfully'
            }, status=status.HTTP_200_OK)
        except Exception as e:
            return Response({
                'success': False,
                'error': str(e)
            }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
    
    @action(detail=False, methods=['post'])
    def cleanup_expired(self, request):
        """Manually trigger cleanup of expired conversations"""
        count = AIConversation.delete_expired_conversations()
        return Response({
            'success': True,
            'deleted_count': count
        }, status=status.HTTP_200_OK)
    
    @action(detail=True, methods=['patch'])
    def update_title(self, request, pk=None):
        """Update conversation title"""
        conversation = self.get_object()
        title = request.data.get('title')
        
        if not title:
            return Response({
                'success': False,
                'error': 'Title is required'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        conversation.title = title
        conversation.save()
        
        return Response({
            'success': True,
            'conversation': AIConversationSerializer(conversation).data
        }, status=status.HTTP_200_OK)