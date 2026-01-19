// lib/services/ai_service.dart
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class AIService {
 static const String _baseUrl = '${BaseUrl.baseUrl}/api/catuc-ai';
  final AuthService _authService;

  AIService(this._authService);

  // Get all conversations
  Future<List<AIConversation>> getConversations() async {
    try {
      final headers = await _authService.getAuthHeaders();
      
      final response = await http.get(
        Uri.parse('$_baseUrl/conversations/'),
        headers: headers,
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final dynamic decoded = json.decode(response.body);
        
        // Handle both list and paginated response
        if (decoded is List) {
          // Direct list response
          return decoded.map((json) => AIConversation.fromJson(json)).toList();
        } else if (decoded is Map<String, dynamic>) {
          // Paginated response with 'results' key
          if (decoded.containsKey('results')) {
            final List<dynamic> data = decoded['results'];
            return data.map((json) => AIConversation.fromJson(json)).toList();
          } else {
            // Single object wrapped in map
            return [AIConversation.fromJson(decoded)];
          }
        }
        
        return [];
      } else {
        throw Exception('Failed to load conversations: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting conversations: $e');
      rethrow;
    }
  }

  // Get specific conversation with messages
  Future<AIConversation> getConversation(int id) async {
    try {
      final headers = await _authService.getAuthHeaders();
      
      final response = await http.get(
        Uri.parse('$_baseUrl/conversations/$id/'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return AIConversation.fromJson(json.decode(response.body));
      } else {
        throw Exception('Failed to load conversation');
      }
    } catch (e) {
      print('Error getting conversation: $e');
      rethrow;
    }
  }

  // Send message and get AI response
  Future<AIMessageResponse> sendMessage({
    int? conversationId,
    required String message,
    required String aiType,
    String? conversationTitle,
  }) async {
    try {
      final headers = await _authService.getAuthHeaders();
      
      final body = {
        'message': message,
        'ai_type': aiType,
        if (conversationId != null) 'conversation_id': conversationId,
        if (conversationTitle != null) 'conversation_title': conversationTitle,
      };

      final response = await http.post(
        Uri.parse('$_baseUrl/conversations/send_message/'),
        headers: headers,
        body: json.encode(body),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return AIMessageResponse.fromJson(data);
      } else {
        final error = json.decode(response.body);
        throw Exception(error['error'] ?? 'Failed to send message');
      }
    } catch (e) {
      print('Error sending message: $e');
      rethrow;
    }
  }

  // Delete conversation
  Future<bool> deleteConversation(int id) async {
    try {
      final headers = await _authService.getAuthHeaders();
      
      final response = await http.delete(
        Uri.parse('$_baseUrl/conversations/$id/delete_conversation/'),
        headers: headers,
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error deleting conversation: $e');
      return false;
    }
  }

  // Update conversation title
  Future<bool> updateConversationTitle(int id, String title) async {
    try {
      final headers = await _authService.getAuthHeaders();
      
      final response = await http.patch(
        Uri.parse('$_baseUrl/conversations/$id/update_title/'),
        headers: headers,
        body: json.encode({'title': title}),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error updating title: $e');
      return false;
    }
  }
}

// Models
class AIConversation {
  final int id;
  final String aiType;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime expiresAt;
  final List<AIMessage>? messages;
  final int messageCount;
  final Map<String, dynamic>? lastMessage;

  AIConversation({
    required this.id,
    required this.aiType,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.expiresAt,
    this.messages,
    required this.messageCount,
    this.lastMessage,
  });

  factory AIConversation.fromJson(Map<String, dynamic> json) {
    return AIConversation(
      id: json['id'],
      aiType: json['ai_type'],
      title: json['title'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      expiresAt: DateTime.parse(json['expires_at']),
      messages: json['messages'] != null
          ? (json['messages'] as List)
              .map((m) => AIMessage.fromJson(m))
              .toList()
          : null,
      messageCount: json['message_count'],
      lastMessage: json['last_message'],
    );
  }
}

class AIMessage {
  final int id;
  final String role;
  final String content;
  final DateTime timestamp;
  final int? tokensUsed;

  AIMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.tokensUsed,
  });

  factory AIMessage.fromJson(Map<String, dynamic> json) {
    return AIMessage(
      id: json['id'],
      role: json['role'],
      content: json['content'],
      timestamp: DateTime.parse(json['timestamp']),
      tokensUsed: json['tokens_used'],
    );
  }
}

class AIMessageResponse {
  final bool success;
  final int conversationId;
  final AIMessage userMessage;
  final AIMessage assistantMessage;
  final AIConversation conversation;

  AIMessageResponse({
    required this.success,
    required this.conversationId,
    required this.userMessage,
    required this.assistantMessage,
    required this.conversation,
  });

  factory AIMessageResponse.fromJson(Map<String, dynamic> json) {
    return AIMessageResponse(
      success: json['success'],
      conversationId: json['conversation_id'],
      userMessage: AIMessage.fromJson(json['user_message']),
      assistantMessage: AIMessage.fromJson(json['assistant_message']),
      conversation: AIConversation.fromJson(json['conversation']),
    );
  }
}