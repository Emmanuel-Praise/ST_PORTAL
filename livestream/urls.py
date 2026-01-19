# livestream/urls.py
from django.urls import path
from . import views

app_name = 'livestream'

urlpatterns = [
    # Livestream management
    path('start/', views.start_livestream, name='start_livestream'),
    path('end/', views.end_livestream, name='end_livestream'),
    path('active/', views.get_active_livestreams, name='active_livestreams'),
    
    # Join/Leave
    path('<int:livestream_id>/join/', views.join_livestream, name='join_livestream'),
    path('<int:livestream_id>/leave/', views.leave_livestream, name='leave_livestream'),
    
    # Comments
    path('<int:livestream_id>/comment/', views.send_comment, name='send_comment'),
    path('<int:livestream_id>/comments/', views.get_livestream_comments, name='get_comments'),
    
    # Stats
    path('stats/', views.get_user_stats, name='user_stats'),
]