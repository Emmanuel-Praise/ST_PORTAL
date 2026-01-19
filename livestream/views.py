# livestream/views.py
from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from django.utils import timezone
from agora_token_builder import RtcTokenBuilder
import time
import secrets
from .models import ActiveLivestream, LivestreamComment, UserLivestreamStats
from .serializers import (
    ActiveLivestreamSerializer,
    LivestreamCommentSerializer,
    UserLivestreamStatsSerializer
)

AGORA_APP_ID = "208176212363447eab85b6805d016d7d"
AGORA_APP_CERTIFICATE = "3444360a6bb34af29268969a6d832472"

def generate_agora_token(channel_name, uid, role='publisher'):
    """Generate Agora RTC token"""
    expiration_time_in_seconds = 3600 * 24  # 24 hours
    current_timestamp = int(time.time())
    privilege_expired_ts = current_timestamp + expiration_time_in_seconds
    
    # Role: 1 for publisher (streamer), 2 for subscriber (viewer)
    role_int = 1 if role == 'publisher' else 2
    
    token = RtcTokenBuilder.buildTokenWithUid(
        AGORA_APP_ID,
        AGORA_APP_CERTIFICATE,
        channel_name,
        uid,
        role_int,
        privilege_expired_ts
    )
    
    return token

@api_view(['POST'])
@permission_classes([IsAuthenticated])
def start_livestream(request):
    """Start a new livestream"""
    try:
        # Check if user already has an active stream
        existing_stream = ActiveLivestream.objects.filter(streamer=request.user, is_active=True).first()
        if existing_stream:
            return Response({
                'error': 'You already have an active livestream'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        # Generate unique channel name
        channel_name = f"live_{request.user.username}_{secrets.token_hex(8)}"
        
        # Generate UID (use user ID)
        uid = request.user.id
        
        # Generate Agora token for publisher
        agora_token = generate_agora_token(channel_name, uid, role='publisher')
        
        # Create livestream
        title = request.data.get('title', f"{request.user.first_name}'s Live Stream")
        livestream = ActiveLivestream.objects.create(
            streamer=request.user,
            channel_name=channel_name,
            agora_token=agora_token,
            agora_uid=uid,
            title=title
        )
        
        serializer = ActiveLivestreamSerializer(livestream)
        
        return Response({
            'livestream': serializer.data,
            'agora_app_id': AGORA_APP_ID,
            'agora_token': agora_token,
            'channel_name': channel_name,
            'uid': uid
        }, status=status.HTTP_201_CREATED)
        
    except Exception as e:
        print(f"❌ Error starting livestream: {str(e)}")
        return Response({
            'error': f'Failed to start livestream: {str(e)}'
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['POST'])
@permission_classes([IsAuthenticated])
def end_livestream(request):
    """End active livestream and save stats"""
    try:
        livestream = ActiveLivestream.objects.filter(
            streamer=request.user,
            is_active=True
        ).first()
        
        if not livestream:
            return Response({
                'error': 'No active livestream found'
            }, status=status.HTTP_404_NOT_FOUND)
        
        # Calculate duration
        duration_seconds = livestream.get_duration_seconds()
        
        # Get or create user stats
        stats, created = UserLivestreamStats.objects.get_or_create(user=request.user)
        stats.add_stream_duration(duration_seconds)
        
        # Delete all comments for this stream
        LivestreamComment.objects.filter(livestream=livestream).delete()
        
        # Delete the livestream
        livestream.delete()
        
        return Response({
            'message': 'Livestream ended successfully',
            'duration_seconds': duration_seconds,
            'stats': UserLivestreamStatsSerializer(stats).data
        }, status=status.HTTP_200_OK)
        
    except Exception as e:
        print(f"❌ Error ending livestream: {str(e)}")
        return Response({
            'error': f'Failed to end livestream: {str(e)}'
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['GET'])
def get_active_livestreams(request):
    """Get all active livestreams"""
    try:
        livestreams = ActiveLivestream.objects.filter(is_active=True)
        serializer = ActiveLivestreamSerializer(livestreams, many=True)
        
        return Response({
            'livestreams': serializer.data
        }, status=status.HTTP_200_OK)
        
    except Exception as e:
        print(f"❌ Error fetching livestreams: {str(e)}")
        return Response({
            'error': f'Failed to fetch livestreams: {str(e)}'
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['POST'])
@permission_classes([IsAuthenticated])
def join_livestream(request, livestream_id):
    """Join a livestream as viewer"""
    try:
        livestream = ActiveLivestream.objects.filter(id=livestream_id, is_active=True).first()
        
        if not livestream:
            return Response({
                'error': 'Livestream not found or ended'
            }, status=status.HTTP_404_NOT_FOUND)
        
        # Generate viewer token
        uid = request.user.id
        agora_token = generate_agora_token(livestream.channel_name, uid, role='subscriber')
        
        # Increment viewer count
        livestream.viewer_count += 1
        livestream.save()
        
        serializer = ActiveLivestreamSerializer(livestream)
        
        return Response({
            'livestream': serializer.data,
            'agora_app_id': AGORA_APP_ID,
            'agora_token': agora_token,
            'channel_name': livestream.channel_name,
            'uid': uid
        }, status=status.HTTP_200_OK)
        
    except Exception as e:
        print(f"❌ Error joining livestream: {str(e)}")
        return Response({
            'error': f'Failed to join livestream: {str(e)}'
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['POST'])
@permission_classes([IsAuthenticated])
def leave_livestream(request, livestream_id):
    """Leave a livestream"""
    try:
        livestream = ActiveLivestream.objects.filter(id=livestream_id, is_active=True).first()
        
        if livestream and livestream.viewer_count > 0:
            livestream.viewer_count -= 1
            livestream.save()
        
        return Response({
            'message': 'Left livestream successfully'
        }, status=status.HTTP_200_OK)
        
    except Exception as e:
        return Response({
            'error': f'Failed to leave livestream: {str(e)}'
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['POST'])
@permission_classes([IsAuthenticated])
def send_comment(request, livestream_id):
    """Send a comment to livestream"""
    try:
        livestream = ActiveLivestream.objects.filter(id=livestream_id, is_active=True).first()
        
        if not livestream:
            return Response({
                'error': 'Livestream not found or ended'
            }, status=status.HTTP_404_NOT_FOUND)
        
        text = request.data.get('text', '').strip()
        if not text:
            return Response({
                'error': 'Comment text is required'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        comment = LivestreamComment.objects.create(
            livestream=livestream,
            user=request.user,
            text=text
        )
        
        serializer = LivestreamCommentSerializer(comment)
        
        return Response({
            'comment': serializer.data
        }, status=status.HTTP_201_CREATED)
        
    except Exception as e:
        print(f"❌ Error sending comment: {str(e)}")
        return Response({
            'error': f'Failed to send comment: {str(e)}'
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['GET'])
def get_livestream_comments(request, livestream_id):
    """Get comments for a livestream"""
    try:
        comments = LivestreamComment.objects.filter(
            livestream_id=livestream_id
        ).order_by('-created_at')[:50]
        
        serializer = LivestreamCommentSerializer(comments, many=True)
        
        return Response({
            'comments': serializer.data
        }, status=status.HTTP_200_OK)
        
    except Exception as e:
        return Response({
            'error': f'Failed to fetch comments: {str(e)}'
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_user_stats(request):
    """Get user's livestream statistics"""
    try:
        stats, created = UserLivestreamStats.objects.get_or_create(user=request.user)
        serializer = UserLivestreamStatsSerializer(stats)
        
        return Response({
            'stats': serializer.data
        }, status=status.HTTP_200_OK)
        
    except Exception as e:
        return Response({
            'error': f'Failed to fetch stats: {str(e)}'
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)