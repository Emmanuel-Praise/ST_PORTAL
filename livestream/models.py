# livestream/models.py
from django.db import models
from django.conf import settings
from django.contrib.auth import get_user_model

from django.utils import timezone
User = get_user_model()

class UserLivestreamStats(models.Model):
    """Persistent storage for user livestream statistics"""
    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='livestream_stats')
    total_stream_duration = models.IntegerField(default=0)  # in seconds
    streams_today = models.IntegerField(default=0)
    today_duration = models.IntegerField(default=0)  # in seconds
    last_stream_date = models.DateField(null=True, blank=True)
    
    def add_stream_duration(self, duration_seconds):
        """Add duration to user's stats"""
        today = timezone.now().date()
        
        # Reset daily count if it's a new day
        if self.last_stream_date != today:
            self.streams_today = 0
            self.today_duration = 0
            self.last_stream_date = today
        
        self.total_stream_duration += duration_seconds
        self.today_duration += duration_seconds
        self.streams_today += 1
        self.save()
    
    def __str__(self):
        return f"{self.user.username} - Total: {self.total_stream_duration}s"

class ActiveLivestream(models.Model):
    """Temporary model for active livestreams - deleted when stream ends"""
    streamer = models.OneToOneField(User, on_delete=models.CASCADE, related_name='active_livestream')
    channel_name = models.CharField(max_length=255, unique=True)
    agora_token = models.TextField()
    agora_uid = models.IntegerField()
    title = models.CharField(max_length=255, default="Live Stream")
    viewer_count = models.IntegerField(default=0)
    started_at = models.DateTimeField(auto_now_add=True)
    is_active = models.BooleanField(default=True)
    
    class Meta:
        ordering = ['-started_at']
    
    def __str__(self):
        return f"{self.streamer.username}'s stream - {self.channel_name}"
    
    def get_duration_seconds(self):
        """Calculate stream duration in seconds"""
        if self.started_at:
            duration = timezone.now() - self.started_at
            return int(duration.total_seconds())
        return 0

class LivestreamComment(models.Model):
    """Comments for active livestreams - deleted when stream ends"""
    livestream = models.ForeignKey(ActiveLivestream, on_delete=models.CASCADE, related_name='comments')
    user = models.ForeignKey(User, on_delete=models.CASCADE)
    text = models.TextField()
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        ordering = ['-created_at']
    
    def __str__(self):
        return f"{self.user.username}: {self.text[:50]}"