from django.shortcuts import render
import logging
logger = logging.getLogger(__name__)

# Create your views here.
# catuc_social/views.py
from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from django.db.models import Q, Count, Exists, OuterRef
from django.shortcuts import get_object_or_404
from .models import Post, Like, Comment, Follow, PostView
from .serializers import (
    PostSerializer, PostCreateSerializer, CommentSerializer,
    UserProfileSerializer, FollowSerializer
)
from accounts.models import User
import cloudinary.uploader

class PostViewSet(viewsets.ModelViewSet):
    """
    ViewSet for Post operations
    """
    permission_classes = [IsAuthenticated]
    
    def get_serializer_class(self):
        if self.action == 'create':
            return PostCreateSerializer
        return PostSerializer
    
    def get_queryset(self):
        """Get posts with engagement-based ranking"""
        return Post.objects.all().select_related('user').prefetch_related('media_items')
    
    @action(detail=False, methods=['get'])
    def feed(self, request):
        """
        Get personalized feed for user
        Algorithm: Mix of followed users + popular posts
        """
        user = request.user
        
        # Get users that current user follows
        following_ids = Follow.objects.filter(
            follower=user
        ).values_list('following_id', flat=True)
        
        # Get posts from followed users (40% of feed)
        following_posts = Post.objects.filter(
            user_id__in=following_ids
        ).order_by('-created_at')[:20]
        
        # Get popular posts excluding already viewed (60% of feed)
        viewed_post_ids = PostView.objects.filter(
            user=user
        ).values_list('post_id', flat=True)
        
        popular_posts = Post.objects.exclude(
            id__in=viewed_post_ids
        ).exclude(
            user=user
        ).order_by('-engagement_score', '-created_at')[:30]
        
        # Combine and shuffle
        all_posts = list(following_posts) + list(popular_posts)
        
        # Sort by engagement score and recency
        all_posts.sort(key=lambda x: (x.engagement_score, x.created_at), reverse=True)
        
        # Limit to 50 posts
        posts = all_posts[:50]
        
        serializer = PostSerializer(posts, many=True, context={'request': request})
        return Response(serializer.data)
    
    @action(detail=True, methods=['post'])
    def like(self, request, pk=None):
        """Like a post"""
        post = self.get_object()
        user = request.user
        
        like, created = Like.objects.get_or_create(user=user, post=post)
        
        if created:
            # Increment like count
            post.likes_count += 1
            post.save(update_fields=['likes_count'])
            post.calculate_engagement_score()
            
            return Response({
                'status': 'liked',
                'likes_count': post.likes_count
            })
        else:
            return Response({
                'status': 'already_liked',
                'likes_count': post.likes_count
            })
    
    @action(detail=True, methods=['post'])
    def unlike(self, request, pk=None):
        """Unlike a post"""
        post = self.get_object()
        user = request.user
        
        deleted_count = Like.objects.filter(user=user, post=post).delete()[0]
        
        if deleted_count > 0:
            # Decrement like count
            post.likes_count = max(0, post.likes_count - 1)
            post.save(update_fields=['likes_count'])
            post.calculate_engagement_score()
            
            return Response({
                'status': 'unliked',
                'likes_count': post.likes_count
            })
        else:
            return Response({
                'status': 'not_liked',
                'likes_count': post.likes_count
            })
    
    @action(detail=True, methods=['get', 'post'])
    def comments(self, request, pk=None):
        """Get or create comments for a post"""
        post = self.get_object()
        
        if request.method == 'GET':
            comments = post.comments.all()
            serializer = CommentSerializer(comments, many=True)
            return Response(serializer.data)
        
        elif request.method == 'POST':
            text = request.data.get('text')
            if not text:
                return Response(
                    {'error': 'Text is required'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            comment = Comment.objects.create(
                user=request.user,
                post=post,
                text=text
            )
            
            # Increment comment count
            post.comments_count += 1
            post.save(update_fields=['comments_count'])
            post.calculate_engagement_score()
            
            serializer = CommentSerializer(comment)
            return Response(serializer.data, status=status.HTTP_201_CREATED)
    
    @action(detail=True, methods=['post'])
    def view(self, request, pk=None):
        """Record a post view"""
        post = self.get_object()
        user = request.user
        watch_duration = request.data.get('watch_duration', 0)
        
        # Create or update view record
        PostView.objects.create(
            user=user,
            post=post,
            watch_duration=watch_duration
        )
        
        # Increment view count
        post.views_count += 1
        post.save(update_fields=['views_count'])
        post.calculate_engagement_score()
        
        return Response({'status': 'view_recorded'})
    
    @action(detail=False, methods=['post'])
    def upload_media(self, request):
        """Upload media to Cloudinary"""
        logger.info(f"Upload media endpoint called")
        
        try:
            # Debug: Check what's in the request
            logger.info(f"Request FILES: {request.FILES}")
            logger.info(f"Request data: {request.data}")
            
            file = request.FILES.get('file')
            if not file:
                logger.error("No file found in request.FILES")
                return Response(
                    {'error': 'No file provided'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            logger.info(f"File found: {file.name}, size: {file.size}, content_type: {file.content_type}")
            
            # Determine resource type
            media_type = request.data.get('media_type', 'image')
            resource_type = 'video' if media_type == 'video' else 'image'
            
            logger.info(f"Uploading to Cloudinary with: media_type={media_type}, resource_type={resource_type}")
            
            # Upload to Cloudinary
            upload_result = cloudinary.uploader.upload(
                file,
                resource_type=resource_type,
                folder='catuc_social',
            )
            
            logger.info(f"Cloudinary upload successful! URL: {upload_result.get('secure_url')}")
            
            # Generate thumbnail for videos
            thumbnail_url = None
            if media_type == 'video':
                thumbnail_url = cloudinary.CloudinaryImage(
                    upload_result['public_id']
                ).build_url(
                    resource_type='video',
                    format='jpg',
                    transformation=[{'quality': 'auto'}]
                )
                logger.info(f"Video thumbnail: {thumbnail_url}")
            
            return Response({
                'media_url': upload_result['secure_url'],
                'thumbnail_url': thumbnail_url,
                'public_id': upload_result['public_id']
            })
            
        except Exception as e:
            logger.error(f"Cloudinary upload error: {str(e)}", exc_info=True)
            return Response(
                {'error': f'Upload failed: {str(e)}'},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

class UserSocialViewSet(viewsets.ViewSet):
    """
    ViewSet for user social operations
    """
    permission_classes = [IsAuthenticated]
    
    @action(detail=False, methods=['get'])
    def my_profile(self, request):
        """Get current user's social profile"""
        user = request.user
        profile_data = self._get_user_profile_data(user, request.user)
        return Response(profile_data)
    
    @action(detail=False, methods=['get'])
    def profile(self, request):
        """Get any user's social profile by user_id"""
        user_id = request.query_params.get('user_id')
        if not user_id:
            return Response(
                {'error': 'user_id is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        user = get_object_or_404(User, id=user_id)
        profile_data = self._get_user_profile_data(user, request.user)
        return Response(profile_data)
    
    @action(detail=False, methods=['get'])
    def search(self, request):
        """Search users by nickname or username"""
        query = request.query_params.get('q', '').strip()
        if not query:
            return Response([])
        
        # Search in User model
        users = User.objects.filter(
            Q(username__icontains=query) |
            Q(first_name__icontains=query) |
            Q(last_name__icontains=query)
        ).exclude(id=request.user.id)[:20]
        
        results = []
        for user in users:
            profile_data = self._get_user_profile_data(user, request.user, minimal=True)
            results.append(profile_data)
        
        return Response(results)
    
    @action(detail=False, methods=['post'])
    def follow(self, request):
        """Follow a user"""
        user_id = request.data.get('user_id')
        if not user_id:
            return Response(
                {'error': 'user_id is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        user_to_follow = get_object_or_404(User, id=user_id)
        
        if user_to_follow == request.user:
            return Response(
                {'error': 'Cannot follow yourself'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        follow, created = Follow.objects.get_or_create(
            follower=request.user,
            following=user_to_follow
        )
        
        return Response({
            'status': 'following' if created else 'already_following'
        })
    
    @action(detail=False, methods=['post'])
    def unfollow(self, request):
        """Unfollow a user"""
        user_id = request.data.get('user_id')
        if not user_id:
            return Response(
                {'error': 'user_id is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        user_to_unfollow = get_object_or_404(User, id=user_id)
        
        deleted_count = Follow.objects.filter(
            follower=request.user,
            following=user_to_unfollow
        ).delete()[0]
        
        return Response({
            'status': 'unfollowed' if deleted_count > 0 else 'not_following'
        })
    
    @action(detail=False, methods=['get'])
    def followers(self, request):
        """Get user's followers"""
        user_id = request.query_params.get('user_id', request.user.id)
        user = get_object_or_404(User, id=user_id)
        
        followers = Follow.objects.filter(following=user).select_related('follower')
        
        results = []
        for follow in followers:
            profile_data = self._get_user_profile_data(follow.follower, request.user, minimal=True)
            results.append(profile_data)
        
        return Response(results)
    
    @action(detail=False, methods=['get'])
    def following(self, request):
        """Get users that user is following"""
        user_id = request.query_params.get('user_id', request.user.id)
        user = get_object_or_404(User, id=user_id)
        
        following = Follow.objects.filter(follower=user).select_related('following')
        
        results = []
        for follow in following:
            profile_data = self._get_user_profile_data(follow.following, request.user, minimal=True)
            results.append(profile_data)
        
        return Response(results)
    
    @action(detail=False, methods=['get'])
    def user_posts(self, request):
        """Get posts by a specific user"""
        user_id = request.query_params.get('user_id', request.user.id)
        user = get_object_or_404(User, id=user_id)
        
        posts = Post.objects.filter(user=user).order_by('-created_at')
        serializer = PostSerializer(posts, many=True, context={'request': request})
        return Response(serializer.data)
    
    # catuc_social/views.py - Update the _get_user_profile_data method:

    def _get_user_profile_data(self, user, current_user, minimal=False):
        """Helper to get user profile data"""
        profile_data = {
            'user_id': user.id,
            'username': user.username,
            'full_name': user.full_name,
            'nickname': user.full_name,
            'profile_picture': None,
            'bio': None,
        }
        
        # Get the current request to build absolute URLs
        request = None
        if hasattr(self, 'request'):
            request = self.request
        elif isinstance(self, viewsets.ViewSet):
            if hasattr(self, 'context') and 'request' in self.context:
                request = self.context['request']
        
        # Get profile based on role
        if user.role == 'student' and hasattr(user, 'student_profile'):
            if hasattr(user.student_profile, 'extended_profile'):
                ext = user.student_profile.extended_profile
                profile_data['nickname'] = ext.nickname or user.full_name
                profile_data['bio'] = ext.bio
                if ext.profile_photo:
                    if request:
                        profile_data['profile_picture'] = request.build_absolute_uri(ext.profile_photo.url)
                    else:
                        profile_data['profile_picture'] = ext.profile_photo.url
        elif user.role == 'teacher' and hasattr(user, 'teacher_profile'):
            if hasattr(user.teacher_profile, 'extended_profile'):
                ext = user.teacher_profile.extended_profile
                profile_data['bio'] = ext.bio
                if ext.profile_photo:
                    if request:
                        profile_data['profile_picture'] = request.build_absolute_uri(ext.profile_photo.url)
                    else:
                        profile_data['profile_picture'] = ext.profile_photo.url
        
        # Fallback to user profile picture
        if not profile_data['profile_picture'] and user.profile_picture:
            if request:
                profile_data['profile_picture'] = request.build_absolute_uri(user.profile_picture.url)
            else:
                profile_data['profile_picture'] = user.profile_picture.url
        
        if not minimal:
            # Add counts
            profile_data['followers_count'] = Follow.objects.filter(following=user).count()
            profile_data['following_count'] = Follow.objects.filter(follower=user).count()
            profile_data['posts_count'] = Post.objects.filter(user=user).count()
            profile_data['is_following'] = Follow.objects.filter(
                follower=current_user,
                following=user
            ).exists() if current_user.is_authenticated else False
        
        return profile_data



# catuc_social/views.py - Add this test view
from django.views.decorators.csrf import csrf_exempt
from django.http import JsonResponse
import json

@csrf_exempt
def test_cloudinary(request):
    """Test endpoint for Cloudinary"""
    try:
        import cloudinary
        import cloudinary.uploader
        
        # Test configuration
        config = cloudinary.config()
        return JsonResponse({
            'cloud_name': config.cloud_name,
            'api_key': config.api_key,
            'api_secret_exists': bool(config.api_secret),
            'status': 'Cloudinary configured successfully'
        })
    except Exception as e:
        return JsonResponse({
            'error': str(e),
            'status': 'Cloudinary configuration failed'
        }, status=500)

