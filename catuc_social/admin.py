# catuc_social/admin.py
from django.contrib import admin
from .models import Post, PostMedia, Like, Comment, Follow, PostView

@admin.register(Post)
class PostAdmin(admin.ModelAdmin):
    list_display = ['title', 'user', 'post_type', 'likes_count', 'comments_count', 'created_at']
    list_filter = ['post_type', 'created_at']
    search_fields = ['title', 'description', 'user__username']
    readonly_fields = ['likes_count', 'comments_count', 'views_count', 'engagement_score']

@admin.register(Comment)
class CommentAdmin(admin.ModelAdmin):
    list_display = ['user', 'post', 'text', 'created_at']
    list_filter = ['created_at']
    search_fields = ['text', 'user__username', 'post__title']

@admin.register(Follow)
class FollowAdmin(admin.ModelAdmin):
    list_display = ['follower', 'following', 'created_at']
    list_filter = ['created_at']
    search_fields = ['follower__username', 'following__username']

admin.site.register(PostMedia)
admin.site.register(Like)
admin.site.register(PostView)