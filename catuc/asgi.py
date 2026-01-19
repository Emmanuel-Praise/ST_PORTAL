# catuc/asgi.py
import os

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'catuc.settings')

import django
django.setup()  # Setup Django early

from channels.routing import ProtocolTypeRouter, URLRouter
from django.core.asgi import get_asgi_application

# Get Django ASGI application
django_asgi_app = get_asgi_application()

# Import your WebSocket routing AFTER Django is setup
from messaging import routing as messaging_routing

# Combine WebSocket routes
websocket_urlpatterns = messaging_routing.websocket_urlpatterns
print("🔧 Checking WebSocket routes...")
print(f"🔧 Number of routes: {len(websocket_urlpatterns)}")
for i, route in enumerate(websocket_urlpatterns):
    print(f"  {i+1}. {route.pattern if hasattr(route, 'pattern') else route}")

# Simple middleware for WebSocket authentication
from channels.middleware import BaseMiddleware
from channels.db import database_sync_to_async
from django.contrib.auth import get_user_model
from rest_framework.authtoken.models import Token
import urllib.parse

class WebSocketAuthMiddleware(BaseMiddleware):
    """Middleware to authenticate WebSocket connections"""
    
    async def __call__(self, scope, receive, send):
        # Clean the path - IMPORTANT FIX!
        path = scope.get('path', '')
        
        # Remove trailing slashes and periods
        if path.endswith('/.'):
            path = path[:-2] + '/'
            scope['path'] = path
            print(f"⚠️ Fixed path with '/.': {path}")
        elif path.endswith('.'):
            path = path[:-1]
            scope['path'] = path
            print(f"⚠️ Fixed path with '.': {path}")
        
        # Try to authenticate user
        scope['user'] = await self.get_user(scope)
        
        print(f"🔧 WebSocket Auth Middleware:")
        print(f"   Path: {scope.get('path')}")
        print(f"   Type: {scope.get('type')}")
        print(f"   User: {scope['user'].username if scope['user'] else 'Anonymous'}")
        
        return await super().__call__(scope, receive, send)
    
    @database_sync_to_async
    def get_user(self, scope):
        """Get user from token in query string or headers"""
        try:
            # Try query string first
            query_string = scope.get('query_string', b'').decode('utf-8')
            if query_string:
                params = urllib.parse.parse_qs(query_string)
                token = params.get('token', [None])[0]
                if token:
                    try:
                        token_obj = Token.objects.get(key=token)
                        print(f"✅ Authenticated via query token: {token_obj.user.username}")
                        return token_obj.user
                    except Token.DoesNotExist:
                        print(f"❌ Invalid token in query")
            
            # Try headers
            headers = dict(scope.get('headers', []))
            for key, value in headers.items():
                if isinstance(key, bytes) and key.decode().lower() == 'authorization':
                    auth_header = value.decode() if isinstance(value, bytes) else str(value)
                    if auth_header.startswith('Token '):
                        token = auth_header[6:].strip()
                        try:
                            token_obj = Token.objects.get(key=token)
                            print(f"✅ Authenticated via header token: {token_obj.user.username}")
                            return token_obj.user
                        except Token.DoesNotExist:
                            print(f"❌ Invalid token in header")
            
            print("⚠️ No valid token found, using AnonymousUser")
            from django.contrib.auth.models import AnonymousUser
            return AnonymousUser()
            
        except Exception as e:
            print(f"❌ Auth error: {e}")
            from django.contrib.auth.models import AnonymousUser
            return AnonymousUser()

# Final ASGI application
application = ProtocolTypeRouter({
    "http": django_asgi_app,
    "websocket": WebSocketAuthMiddleware(
        URLRouter(websocket_urlpatterns)
    ),
})