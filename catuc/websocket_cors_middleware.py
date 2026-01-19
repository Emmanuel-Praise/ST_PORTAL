# Create a new file: catuc/websocket_cors_middleware.py
from channels.middleware import BaseMiddleware

class WebSocketCORSMiddleware(BaseMiddleware):
    """Middleware to handle CORS for WebSocket connections"""
    
    async def __call__(self, scope, receive, send):
        # Check if it's a WebSocket connection
        if scope['type'] == 'websocket':
            # Extract headers
            headers = dict(scope.get('headers', []))
            
            # Check origin
            origin = None
            for key, value in headers.items():
                if isinstance(key, bytes) and key.decode().lower() == 'origin':
                    origin = value.decode() if isinstance(value, bytes) else str(value)
            
            # Allow all origins in development
            if origin:
                print(f"🌐 WebSocket connection from origin: {origin}")
            
            # Always accept the connection
            return await super().__call__(scope, receive, send)
        
        return await super().__call__(scope, receive, send)