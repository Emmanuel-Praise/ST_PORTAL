# course_chat/apps.py
from django.apps import AppConfig

class CourseChatConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'course_chat'
    
    def ready(self):
        # Import and connect signals
        import course_chat.signals