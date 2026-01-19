# catuc_social/serializers.py
from rest_framework import serializers
from .models import Post, PostMedia, Like, Comment, Follow, PostView
from accounts.models import User

class PostMediaSerializer(serializers.ModelSerializer):
    class Meta:
        model = PostMedia
        fields = ['id', 'media_url', 'media_type', 'order']


class AuthorProfileSerializer(serializers.Serializer):
    """Serializer for author profile info"""
    user_id = serializers.IntegerField()
    username = serializers.CharField()
    full_name = serializers.CharField()
    nickname = serializers.CharField()
    profile_picture = serializers.CharField(allow_null=True)


class CommentSerializer(serializers.ModelSerializer):
    author = serializers.SerializerMethodField()
    
    class Meta:
        model = Comment
        fields = ['id', 'author', 'text', 'created_at', 'updated_at']
        read_only_fields = ['created_at', 'updated_at']
    
    def get_author(self, obj):
        # Use nickname if available, otherwise fallback to username
        author_info = obj.author_info
        if not author_info.get('nickname'):
            author_info['nickname'] = author_info.get('username', 'User')
        return author_info


class PostSerializer(serializers.ModelSerializer):
    author = serializers.SerializerMethodField()
    media_items = PostMediaSerializer(many=True, read_only=True)
    is_liked = serializers.SerializerMethodField()
    is_following_author = serializers.SerializerMethodField()
    
    class Meta:
        model = Post
        fields = [
            'id', 'author', 'title', 'description', 'post_type',
            'media_url', 'thumbnail_url', 'media_items',
            'likes_count', 'comments_count', 'views_count', 'shares_count',
            'engagement_score', 'is_liked', 'is_following_author',
            'created_at', 'updated_at'
        ]
        read_only_fields = [
            'likes_count', 'comments_count', 'views_count', 'shares_count',
            'engagement_score', 'created_at', 'updated_at'
        ]
    
    def get_author(self, obj):
        # Use nickname if available, otherwise fallback to username
        profile_data = obj.author_profile
        # Ensure nickname is used
        if not profile_data.get('nickname'):
            profile_data['nickname'] = profile_data.get('username', 'User')
        return profile_data
    
    def get_is_liked(self, obj):
        request = self.context.get('request')
        if request and request.user.is_authenticated:
            return Like.objects.filter(user=request.user, post=obj).exists()
        return False
    
    def get_is_following_author(self, obj):
        request = self.context.get('request')
        if request and request.user.is_authenticated:
            return Follow.objects.filter(
                follower=request.user,
                following=obj.user
            ).exists()
        return False
class PostCreateSerializer(serializers.ModelSerializer):
    """Serializer for creating posts"""
    
    class Meta:
        model = Post
        fields = ['title', 'description', 'post_type', 'media_url', 'thumbnail_url']
    
    def create(self, validated_data):
        request = self.context.get('request')
        validated_data['user'] = request.user
        return super().create(validated_data)


class UserProfileSerializer(serializers.Serializer):
    """Serializer for user profile in social context"""
    user_id = serializers.IntegerField()
    username = serializers.CharField()
    full_name = serializers.CharField()
    nickname = serializers.CharField()
    profile_picture = serializers.CharField(allow_null=True)
    followers_count = serializers.IntegerField()
    following_count = serializers.IntegerField()
    posts_count = serializers.IntegerField()
    is_following = serializers.BooleanField()
    bio = serializers.CharField(allow_null=True)


class FollowSerializer(serializers.ModelSerializer):
    follower_info = serializers.SerializerMethodField()
    following_info = serializers.SerializerMethodField()
    
    class Meta:
        model = Follow
        fields = ['id', 'follower_info', 'following_info', 'created_at']
        read_only_fields = ['created_at']
    
    def get_follower_info(self, obj):
        return {
            'user_id': obj.follower.id,
            'username': obj.follower.username,
            'full_name': obj.follower.full_name,
        }
    
    def get_following_info(self, obj):
        return {
            'user_id': obj.following.id,
            'username': obj.following.username,
            'full_name': obj.following.full_name,
        }