# events/urls.py
from django.urls import path
from . import views

urlpatterns = [
    path('events/', views.get_events, name='get_events'),
    path('events/upcoming/', views.get_upcoming_events, name='upcoming_events'),
    path('events/<int:event_id>/', views.get_event_detail, name='event_detail'),
    path('events/<int:event_id>/register/', views.register_for_event, name='register_event'),
]