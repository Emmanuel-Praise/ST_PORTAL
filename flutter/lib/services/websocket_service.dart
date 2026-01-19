import 'dart:convert';
import 'dart:async';
import 'package:catuc/base_url/base_url.dart';
import 'package:web_socket_channel/io.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WebSocketService {
  // Change const to final to allow string interpolation with method calls
  static final String _wsUrl = '${BaseUrl.baseUrl.replaceFirst('http', 'ws')}/ws/chat/';
  
  IOWebSocketChannel? _channel;
  Function(Map<String, dynamic>)? _onMessage;
  Function(String)? _onMessageRead;
  Function()? _onConnected;
  bool _isConnected = false;
  
  Future<void> connect() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        print('❌ No auth token for WebSocket');
        return;
      }
      
      // Close existing connection
      if (_channel != null) {
        await _channel!.sink.close();
      }
      
      // Connect with token
      _channel = IOWebSocketChannel.connect(
        '$_wsUrl?token=$token',
        headers: {'Authorization': 'Token $token'},
      );
      
      _channel!.stream.listen(
        (message) => _handleMessage(message),
        onError: (error) {
          print('WebSocket error: $error');
          _isConnected = false;
          _reconnect();
        },
        onDone: () {
          print('WebSocket closed');
          _isConnected = false;
          _reconnect();
        },
      );
      
      _isConnected = true;
      print('✅ WebSocket connected');
      if (_onConnected != null) _onConnected!();
      
    } catch (e) {
      print('❌ WebSocket error: $e');
      _isConnected = false;
      _reconnect();
    }
  }
  
  void _handleMessage(dynamic message) {
    try {
      final Map<String, dynamic> data = json.decode(message);
      
      // Handle read receipt notifications
      if (data['type'] == 'message_read') {
        final messageId = data['message_id']?.toString();
        if (messageId != null && _onMessageRead != null) {
          print('👁️ WebSocket: Message $messageId was read');
          _onMessageRead!(messageId);
        }
        return;
      }
      
      // Handle other messages
      if (_onMessage != null) {
        _onMessage!(data);
      }
    } catch (e) {
      print('Error handling WebSocket message: $e');
    }
  }
  
  void _reconnect() {
    Timer(const Duration(seconds: 3), () => connect());
  }
  
  void joinConversation(String conversationId) {
    if (_channel != null && _isConnected) {
      _channel!.sink.add(json.encode({
        'action': 'join_conversation',
        'conversation_id': conversationId,
      }));
    }
  }
  
  void leaveConversation(String conversationId) {
    if (_channel != null && _isConnected) {
      _channel!.sink.add(json.encode({
        'action': 'leave_conversation',
        'conversation_id': conversationId,
      }));
    }
  }
  
  void sendMessage({
    required String conversationId,
    required String content,
  }) {
    if (_channel != null && _isConnected) {
      _channel!.sink.add(json.encode({
        'action': 'send_message',
        'conversation_id': conversationId,
        'content': content,
        'type': 'text',
      }));
    }
  }
  
  void sendReadReceipt(String messageId, String conversationId) {
    if (_channel != null && _isConnected) {
      _channel!.sink.add(json.encode({
        'action': 'read_message',
        'message_id': messageId,
        'conversation_id': conversationId,
      }));
    }
  }
  
  void sendTypingIndicator(String conversationId) {
    if (_channel != null && _isConnected) {
      _channel!.sink.add(json.encode({
        'action': 'typing',
        'conversation_id': conversationId,
      }));
    }
  }
  
  void setOnMessageCallback(Function(Map<String, dynamic>) callback) {
    _onMessage = callback;
  }
  
  void setOnMessageReadCallback(Function(String) callback) {
    _onMessageRead = callback;
  }
  
  void setOnConnectedCallback(Function() callback) {
    _onConnected = callback;
  }
  
  bool get isConnected => _isConnected;
  
  void disconnect() {
    _channel?.sink.close();
    _channel = null;
    _isConnected = false;
  }
}