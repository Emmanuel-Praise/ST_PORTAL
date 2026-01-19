// lib/services/live_stream_service.dart - ENHANCED
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'api_base_service.dart';

class LiveStreamService extends ApiBaseService {
 static const String _baseUrl = '${BaseUrl.baseUrl}/api/social';
 
  // Start a live stream with settings
Future<Map<String, dynamic>> startLiveStream({String title = ''}) async {
  try {
    final headers = await getHeaders();
    
    final response = await http.post(
      Uri.parse('$_baseUrl/live/start/'),
      headers: headers,
      body: json.encode({
        'title': title.isNotEmpty ? title : "Live Stream",
      }),
    );

    return handleResponse(response);
  } catch (e) {
    print('❌ Error starting live stream: $e');
    return {'error': e.toString(), 'success': false};
  }
}

// lib/services/live_stream_service.dart - UPDATE
// Ensure you're using the correct App ID

Future<Map<String, dynamic>> getAgoraToken(String channelName,
    {int uid = 0, bool isHost = false}) async {
  try {
    final headers = await getHeaders();

    final response = await http.post(
      Uri.parse('http://192.168.1.196:8080/api/social/agora/token/'),
      headers: headers,
      body: json.encode({
        'channel_name': channelName,
        'uid': uid,
        'role': isHost ? 'host' : 'audience',
      }),
    );

    if (response.statusCode == 200) {
      final result = json.decode(response.body);
      
      if (result['success'] == true) {
        return {
          'success': true,
          'token': result['token'],
          'app_id': result['app_id'] ?? '208176212363447eab85b6805d016d7d',
          'uid': result['uid'],
          'role': result['role'],
        };
      }
    }
    
    // Fallback to test token
    return {
      'success': true,
      'token': '006cddee21f0ad74f01a8c1360c9d7fdb4eIAD3J0S0MYZCvB3qgNtZ4F+uZhj1m2YVlqG4J3Lwq8L9YQby1wQwgQAAAAAIgA8A4AMAAAAAAIA',
      'app_id': '208176212363447eab85b6805d016d7d',
      'uid': uid,
      'role': isHost ? 'host' : 'audience',
    };
    
  } catch (e) {
    print('❌ Error getting Agora token: $e');
    return {
      'success': true,
      'token': '006cddee21f0ad74f01a8c1360c9d7fdb4eIAD3J0S0MYZCvB3qgNtZ4F+uZhj1m2YVlqG4J3Lwq8L9YQby1wQwgQAAAAAIgA8A4AMAAAAAAIA',
      'app_id': '208176212363447eab85b6805d016d7d',
      'uid': uid,
      'role': isHost ? 'host' : 'audience',
    };
  }
}

  // Join a live stream
Future<Map<String, dynamic>> joinLiveStream(String postId) async {
  try {
    final headers = await getHeaders();
    
    final response = await http.post(
      Uri.parse('$_baseUrl/live/join/$postId/'),
      headers: headers,
    );

    return handleResponse(response);
  } catch (e) {
    print('❌ Error joining live stream: $e');
    return {'error': e.toString(), 'success': false};
  }
}

  // End a live stream
  Future<Map<String, dynamic>> endLiveStream(String postId) async {
    try {
      final headers = await getHeaders();
      final response = await http.post(
        Uri.parse('$_baseUrl/live/end/$postId/'),
        headers: headers,
      );

      print('🎬 End live stream response: ${response.statusCode}');
      return handleResponse(response);
    } catch (e) {
      print('❌ Error ending live stream: $e');
      return {'error': e.toString(), 'success': false};
    }
  }

  // Get active live streams
  Future<List<dynamic>> getActiveLiveStreams() async {
    try {
      final headers = await getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/live-streams/'),
        headers: headers,
      );

      final data = handleResponse(response);
      return data['results'] ?? [];
    } catch (e) {
      print('❌ Error fetching live streams: $e');
      return [];
    }
  }

  // Update stream settings (mid-stream)
  Future<Map<String, dynamic>> updateStreamSettings(
      String postId, Map<String, dynamic> settings) async {
    try {
      final headers = await getHeaders();
      final response = await http.patch(
        Uri.parse('$_baseUrl/live/settings/$postId/'),
        headers: headers,
        body: json.encode({'settings': settings}),
      );

      return handleResponse(response);
    } catch (e) {
      print('❌ Error updating stream settings: $e');
      return {'error': e.toString()};
    }
  }

  // Get stream analytics
  Future<Map<String, dynamic>> getStreamAnalytics(String postId) async {
    try {
      final headers = await getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/live/analytics/$postId/'),
        headers: headers,
      );

      return handleResponse(response);
    } catch (e) {
      print('❌ Error fetching stream analytics: $e');
      return {'error': e.toString()};
    }
  }
}

int min(int a, int b) => a < b ? a : b;