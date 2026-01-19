import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/services/auth_service.dart';

class ApiService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api';

  // Generic GET request
  Future<Map<String, dynamic>> get(String endpoint) async {
    try {
      final authService = AuthService();
      final headers = await authService.getAuthHeaders();

      // Remove double slashes if any
      String url = endpoint.startsWith('http')
          ? endpoint
          : '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');

      print('🌐 GET: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );

      print('Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'error': errorData['error'] ??
              'Request failed with status: ${response.statusCode}',
          'statusCode': response.statusCode,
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

  // Generic POST request
  Future<Map<String, dynamic>> post(
      String endpoint, Map<String, dynamic> data) async {
    try {
      final authService = AuthService();
      final headers = await authService.getAuthHeaders();

      String url = endpoint.startsWith('http')
          ? endpoint
          : '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');

      print('🌐 POST: $url');
      print('📦 Data: $data');

      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: json.encode(data),
      );

      print('Response status: ${response.statusCode}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final responseData = json.decode(response.body);
        return {
          'success': true,
          'data': responseData,
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'error': errorData['error'] ??
              'Request failed with status: ${response.statusCode}',
          'statusCode': response.statusCode,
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

  // Teacher specific endpoint - this is what was missing
  Future<Map<String, dynamic>> getTeacherDashboard(String teacherId) async {
    return await get('teachers/dashboard/$teacherId/');
  }

  Future<Map<String, dynamic>> getTeacherProfile(String teacherId) async {
    return await get('teachers/profile/$teacherId/');
  }

  Future<Map<String, dynamic>> getTeacherCourses(String teacherId) async {
    return await get('teachers/courses/$teacherId/');
  }

  Future<Map<String, dynamic>> getTeacherActivities(String teacherId) async {
    return await get('teachers/activities/$teacherId/');
  }

  Future<Map<String, dynamic>> createTeacherActivity(
      String teacherId, Map<String, dynamic> data) async {
    return await post('teachers/activities/$teacherId/create-api/', data);
  }

Future<Map<String, dynamic>> deleteTeacherActivity(
    String teacherId, int activityId) async {
  try {
    final authService = AuthService();
    final headers = await authService.getAuthHeaders();
    
    String url = '${_baseUrl}/teachers/activities/$teacherId/delete/$activityId/';
    
    print('🗑️ DELETE: $url');
    
    // Try DELETE method first
    final response = await http.delete(
      Uri.parse(url),
      headers: headers,
    );
    
    print('Response status: ${response.statusCode}');
    
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return {
        'success': true,
        'data': data,
      };
    } else if (response.statusCode == 405) {
      // If DELETE is not allowed, try POST
      print('⚠️ DELETE method not allowed, trying POST...');
      return await post('teachers/activities/$teacherId/delete/$activityId/', {});
    } else {
      final errorData = json.decode(response.body);
      return {
        'success': false,
        'error': errorData['error'] ?? 
                'Request failed with status: ${response.statusCode}',
        'statusCode': response.statusCode,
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


  Future<Map<String, dynamic>> getTeacherNotifications(String teacherId) async {
    return await get('teachers/notifications/$teacherId/');
  }

  Future<Map<String, dynamic>> getTeacherFullAnnouncements(
      String teacherId) async {
    return await get('teachers/my-announcements/$teacherId/');
  }

  Future<Map<String, dynamic>> getTeacherAllActivities(String teacherId) async {
    return await get('teachers/all-activities/$teacherId/');
  }

  Future<Map<String, dynamic>> getTeacherAllCourses(String teacherId) async {
    return await get('teachers/all-courses/$teacherId/');
  }
}
