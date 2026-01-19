# livestream/admin.py
from django.contrib import admin
from .models import ActiveLivestream, LivestreamComment, UserLivestreamStats

@admin.register(ActiveLivestream)
class ActiveLivestreamAdmin(admin.ModelAdmin):
    list_display = ['streamer', 'title', 'viewer_count', 'started_at', 'is_active']
    list_filter = ['is_active', 'started_at']
    search_fields = ['streamer__username', 'title', 'channel_name']
    readonly_fields = ['started_at']

@admin.register(LivestreamComment)
class LivestreamCommentAdmin(admin.ModelAdmin):
    list_display = ['user', 'livestream', 'text', 'created_at']
    list_filter = ['created_at']
    search_fields = ['user__username', 'text']
    readonly_fields = ['created_at']

@admin.register(UserLivestreamStats)
class UserLivestreamStatsAdmin(admin.ModelAdmin):
    list_display = ['user', 'total_stream_duration', 'streams_today', 'today_duration', 'last_stream_date']
    list_filter = ['last_stream_date']
    search_fields = ['user__username']
    readonly_fields = ['last_stream_date']

# ==========================================
# livestream/apps.py
from django.apps import AppConfig

class LivestreamConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'livestream'
    verbose_name = 'Livestream'

