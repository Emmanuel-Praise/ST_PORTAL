# catuc_social/models.py
from django.db import models
from django.conf import settings
from accounts.models import User
from profiles.models import StudentProfile, TeacherProfile
import cloudinary
import cloudinary.uploader
from django.db.models import Q

class Post(models.Model):
    """Social media posts"""
    POST_TYPE_CHOICES = [
        ('photo', 'Photo'),
        ('album', 'Album'),
        ('video', 'Video'),
        ('text', 'Text'),
    ]
    
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='social_posts')
    title = models.CharField(max_length=200)
    description = models.TextField(blank=True)
    post_type = models.CharField(max_length=10, choices=POST_TYPE_CHOICES)
    
    # Cloudinary URLs
    media_url = models.URLField(max_length=500, blank=True, null=True)
    thumbnail_url = models.URLField(max_length=500, blank=True, null=True)
    
    # Engagement metrics
    likes_count = models.IntegerField(default=0)
    comments_count = models.IntegerField(default=0)
    views_count = models.IntegerField(default=0)
    shares_count = models.IntegerField(default=0)
    
    # Algorithm scoring
    engagement_score = models.FloatField(default=0.0, db_index=True)
    
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        ordering = ['-engagement_score', '-created_at']
        indexes = [
            models.Index(fields=['user', '-created_at']),
            models.Index(fields=['-engagement_score', '-created_at']),
        ]
    
    def __str__(self):
        return f"{self.user.username} - {self.title}"
    
    def calculate_engagement_score(self):
        """Calculate engagement score for algorithm"""
        import math
        from django.utils import timezone
        
        # Time decay factor (newer posts get higher scores)
        hours_old = (timezone.now() - self.created_at).total_seconds() / 3600
        time_decay = 1 / (1 + math.log(hours_old + 1))
        
        # Engagement metrics with weights
        engagement = (
            self.likes_count * 2 +
            self.comments_count * 5 +
            self.shares_count * 10 +
            self.views_count * 0.1
        )
        
        # Final score
        self.engagement_score = engagement * time_decay
        self.save(update_fields=['engagement_score'])
        
        return self.engagement_score
    
    @property
    def author_profile(self):
        """Get author's profile info"""
        user = self.user
        profile_data = {
            'user_id': user.id,
            'username': user.username,
            'full_name': user.full_name,
            'profile_picture': None,
            'nickname': None,
        }
        
        # Get profile based on role
        if user.role == 'student' and hasattr(user, 'student_profile'):
            if hasattr(user.student_profile, 'extended_profile'):
                ext = user.student_profile.extended_profile
                profile_data['nickname'] = ext.nickname or user.full_name
                if ext.profile_photo:
                    profile_data['profile_picture'] = ext.profile_photo.url
        elif user.role == 'teacher' and hasattr(user, 'teacher_profile'):
            if hasattr(user.teacher_profile, 'extended_profile'):
                ext = user.teacher_profile.extended_profile
                profile_data['nickname'] = user.full_name
                if ext.profile_photo:
                    profile_data['profile_picture'] = ext.profile_photo.url
        
        # Fallback to user profile picture
        if not profile_data['profile_picture'] and user.profile_picture:
            profile_data['profile_picture'] = user.profile_picture.url
        
        if not profile_data['nickname']:
            profile_data['nickname'] = user.full_name
            
        return profile_data


class PostMedia(models.Model):
    """For album posts with multiple media files"""
    post = models.ForeignKey(Post, on_delete=models.CASCADE, related_name='media_items')
    media_url = models.URLField(max_length=500)
    media_type = models.CharField(max_length=10, choices=[
        ('photo', 'Photo'),
        ('video', 'Video'),
    ])
    order = models.IntegerField(default=0)
    
    class Meta:
        ordering = ['order']
    
    def __str__(self):
        return f"Media for {self.post.title}"


class Like(models.Model):
    """Post likes"""
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='post_likes')
    post = models.ForeignKey(Post, on_delete=models.CASCADE, related_name='likes')
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        unique_together = ('user', 'post')
        indexes = [
            models.Index(fields=['user', 'post']),
            models.Index(fields=['post', '-created_at']),
        ]
    
    def __str__(self):
        return f"{self.user.username} likes {self.post.title}"


class Comment(models.Model):
    """Post comments"""
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='post_comments')
    post = models.ForeignKey(Post, on_delete=models.CASCADE, related_name='comments')
    text = models.TextField()
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['post', '-created_at']),
        ]
    
    def __str__(self):
        return f"{self.user.username} on {self.post.title}"
    
    @property
    def author_info(self):
        """Get comment author info"""
        user = self.user
        info = {
            'user_id': user.id,
            'username': user.username,
            'full_name': user.full_name,
            'profile_picture': None,
            'nickname': None,
        }
        
        # Get profile info
        if user.role == 'student' and hasattr(user, 'student_profile'):
            if hasattr(user.student_profile, 'extended_profile'):
                ext = user.student_profile.extended_profile
                info['nickname'] = ext.nickname or user.full_name
                if ext.profile_photo:
                    info['profile_picture'] = ext.profile_photo.url
        elif user.role == 'teacher' and hasattr(user, 'teacher_profile'):
            if hasattr(user.teacher_profile, 'extended_profile'):
                ext = user.teacher_profile.extended_profile
                info['nickname'] = user.full_name
                if ext.profile_photo:
                    info['profile_picture'] = ext.profile_photo.url
        
        if not info['profile_picture'] and user.profile_picture:
            info['profile_picture'] = user.profile_picture.url
        
        if not info['nickname']:
            info['nickname'] = user.full_name
            
        return info


class Follow(models.Model):
    """User follows"""
    follower = models.ForeignKey(User, on_delete=models.CASCADE, related_name='following')
    following = models.ForeignKey(User, on_delete=models.CASCADE, related_name='followers')
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        unique_together = ('follower', 'following')
        indexes = [
            models.Index(fields=['follower', 'following']),
            models.Index(fields=['following', '-created_at']),
        ]
    
    def __str__(self):
        return f"{self.follower.username} follows {self.following.username}"


class PostView(models.Model):
    """Track post views for analytics"""
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='post_views')
    post = models.ForeignKey(Post, on_delete=models.CASCADE, related_name='views')
    viewed_at = models.DateTimeField(auto_now_add=True)
    watch_duration = models.IntegerField(default=0, help_text="Duration in seconds")
    
    class Meta:
        indexes = [
            models.Index(fields=['post', '-viewed_at']),
            models.Index(fields=['user', '-viewed_at']),
        ]
    
    def __str__(self):
        return f"{self.user.username} viewed {self.post.title}"