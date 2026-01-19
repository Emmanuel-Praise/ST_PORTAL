// lib/services/chat_display_service.dart
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ChatDisplayService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/messaging';

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    
    if (token == null || token.isEmpty) {
      throw Exception('No authentication token');
    }
    
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Token $token',
    };
  }

  Future<Map<String, dynamic>?> getChatDisplayData(String conversationId) async {
    try {
      final headers = await _getHeaders();
      final url = '$_baseUrl/chat-display/$conversationId/';
      
      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      print('❌ Error getting chat display data: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>?> getMultipleChatDisplayData(List<String> conversationIds) async {
    try {
      final headers = await _getHeaders();
      final url = '$_baseUrl/multiple-chat-display/';
      
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: json.encode({'conversation_ids': conversationIds}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['results'] ?? []);
      }
      return null;
    } catch (e) {
      print('❌ Error getting multiple chat display data: $e');
      return null;
    }
  }
}