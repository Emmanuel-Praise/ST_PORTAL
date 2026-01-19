from django.urls import path, include
from rest_framework.routers import DefaultRouter

from . import consumers
from . import views

router = DefaultRouter()
router.register(r'conversations', views.ConversationViewSet, basename='conversation')
router.register(r'private-chats', views.PrivateChatViewSet, basename='private-chat')
router.register(r'groups', views.GroupViewSet, basename='group')
router.register(r'messages', views.MessageViewSet, basename='message')


urlpatterns = [
    path('', include(router.urls)),
    path('search/users/', views.UserSearchView.as_view(), name='user-search'),
    path('search/users/', views.UserSearchView.as_view(), name='user-search'),
    path('debug-conversations/', views.debug_conversations, name='debug_conversations'),
    path('list-conversations/', views.list_user_conversations, name='list_conversations'),
    path('raw-conversations/', views.raw_conversations, name='raw_conversations'),
     path('messages/<uuid:message_id>/mark-read/', 
         views.MarkMessageAsReadView.as_view(), 
         name='mark-message-read'),
    path('conversations/<uuid:pk>/leave/', 
         views.ConversationViewSet.as_view({'post': 'leave'}), 
         name='conversation-leave'),
    path('conversations/<uuid:pk>/participants/<int:user_id>/remove/', 
         views.ConversationViewSet.as_view({'delete': 'remove_participant'}), 
         name='conversation-remove-participant'),
         # messaging/urls.py
path('contacts/', views.ContactListView.as_view(), name='contact-list'),
]

websocket_urlpatterns = [
    path('ws/chat/', consumers.ChatConsumer.as_asgi()),
    
]