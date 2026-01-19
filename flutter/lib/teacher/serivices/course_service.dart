// lib/teacher/serivices/course_service.dart
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/services/auth_service.dart';

class CourseService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api';

  final AuthService _authService = AuthService();

  // Generic GET request
  Future<Map<String, dynamic>> _get(String endpoint) async {
    try {
      final headers = await _authService.getAuthHeaders();
      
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

  // Get all courses for a teacher
  Future<Map<String, dynamic>> getTeacherCourses(String teacherId) async {
    return await _get('teachers/courses-list/$teacherId/');
  }

  // Get course details by ID
  Future<Map<String, dynamic>> getCourseDetails(int courseId) async {
    return await _get('teachers/course-details/$courseId/');
  }

  // Get teacher's courses with statistics
  Future<List<dynamic>> fetchTeacherCourses(String teacherId) async {
    final response = await getTeacherCourses(teacherId);
    
    if (response['success'] == true) {
      return response['data']['courses'] ?? [];
    } else {
      throw Exception('Failed to load courses: ${response['error']}');
    }
  }

  // Get single course by ID
  Future<dynamic> fetchCourseDetails(int courseId) async {
    final response = await getCourseDetails(courseId);
    
    if (response['success'] == true) {
      return response['data']['course'];
    } else {
      throw Exception('Failed to load course details: ${response['error']}');
    }
  }
}