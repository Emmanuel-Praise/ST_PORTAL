// services/profile_api_service.dart - SIMPLE VERSION
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/services/auth_service.dart';

class ProfileApiService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/profiles';

  Future<Map<String, dynamic>> _request(String method, String endpoint, Map<String, dynamic>? data) async {
    try {
      final authService = AuthService();
      final headers = await authService.getAuthHeaders();
      headers['Content-Type'] = 'application/json';

      String url = '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');

      print('🌐 $method: $url');
      if (data != null) print('📦 Data: $data');

      final uri = Uri.parse(url);
      http.Response response;

      if (method == 'GET') {
        response = await http.get(uri, headers: headers);
      } else if (method == 'POST') {
        response = await http.post(uri, headers: headers, body: json.encode(data));
      } else if (method == 'PATCH') {
        response = await http.patch(uri, headers: headers, body: json.encode(data));
      } else {
        throw Exception('Method $method not supported');
      }

      print('Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        return {
          'success': true,
          'data': result,
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'error': errorData['error'] ?? 'Request failed: ${response.statusCode}',
        };
      }
    } catch (e) {
      print('❌ API Error: $e');
      return {
        'success': false,
        'error': 'Connection error: $e',
      };
    }
  }

// In ProfileApiService.getTeacherProfile method, ensure we handle null:
Future<Map<String, dynamic>> getTeacherProfile(String teacherId) async {
  final result = await _request('GET', 'teacher/$teacherId/profile/', null);
  
  // Ensure data is always a Map, even if null
  if (result['success']) {
    final data = result['data'];
    return {
      'success': true,
      'data': data is Map ? data : {},
    };
  }
  
  return result;
}

  // Update teacher profile
  Future<Map<String, dynamic>> updateTeacherProfile(String teacherId, Map<String, dynamic> data) async {
    return await _request('POST', 'teacher/$teacherId/update/', data);
  }

  // Upload profile photo
  Future<Map<String, dynamic>> uploadProfilePhoto(String teacherId, String imagePath) async {
    try {
      final authService = AuthService();
      final headers = await authService.getAuthHeaders();
      headers.remove('Content-Type');

      final uri = Uri.parse('$_baseUrl/teacher/$teacherId/photo/');
      var request = http.MultipartRequest('POST', uri);
      
      request.headers.addAll(headers);
      request.files.add(await http.MultipartFile.fromPath('profile_photo', imagePath));

      print('📸 Uploading photo: $imagePath');
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        return {
          'success': false,
          'error': 'Upload failed: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Upload error: $e',
      };
    }
  }

  // Get teacher courses
  Future<Map<String, dynamic>> getTeacherCourses(String teacherId) async {
    return await _request('GET', 'teacher/$teacherId/courses/', null);
  }

  // Get teacher schedule
  Future<Map<String, dynamic>> getTeacherSchedule(String teacherId) async {
    return await _request('GET', 'teacher/$teacherId/schedule/', null);
  }

  // Get schedule by day
  Future<Map<String, dynamic>> getTeacherScheduleByDay(String teacherId, String day) async {
    return await _request('GET', 'teacher/$teacherId/schedule/$day/', null);
  }

  // Test API
  Future<Map<String, dynamic>> testApi() async {
    return await _request('GET', 'test/', null);
  }
}