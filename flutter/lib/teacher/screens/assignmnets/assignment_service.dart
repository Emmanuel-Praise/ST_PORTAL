// lib/teacher/services/assignment_service.dart - UPDATED
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/services/auth_service.dart';

class AssignmentService {
  final AuthService _authService = AuthService();
  
  static const String _baseUrl = '${BaseUrl.baseUrl}/api';
  
  Future<Map<String, dynamic>> _request(String method, String endpoint, {Map<String, dynamic>? data}) async {
    try {
      final headers = await _authService.getAuthHeaders();
      headers['Content-Type'] = 'application/json';
      
      String url = endpoint.startsWith('http') 
          ? endpoint 
          : '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');
      
      print('🌐 Assignment API: $method $url');
      if (data != null) print('📦 Data: $data');
      
      final response = method == 'POST' 
          ? await _makePostRequest(url, headers, data)
          : await _makeGetRequest(url, headers);
      
      print('Response status: ${response.statusCode}');
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        try {
          final responseData = json.decode(response.body);
          return {
            'success': true,
            'data': responseData,
          };
        } catch (e) {
          return {
            'success': true,
            'data': {'message': 'Success'},
          };
        }
      } else {
        try {
          final errorData = json.decode(response.body);
          return {
            'success': false,
            'error': errorData['error'] ?? errorData['detail'] ?? 'Request failed with status: ${response.statusCode}',
            'statusCode': response.statusCode,
          };
        } catch (e) {
          return {
            'success': false,
            'error': 'Request failed with status: ${response.statusCode}',
            'statusCode': response.statusCode,
          };
        }
      }
    } catch (e) {
      print('❌ Assignment API Error: $e');
      return {
        'success': false,
        'error': 'Connection error: $e',
      };
    }
  }
  
  Future<http.Response> _makeGetRequest(String url, Map<String, String> headers) async {
    return await http.get(Uri.parse(url), headers: headers);
  }
  
  Future<http.Response> _makePostRequest(String url, Map<String, String> headers, Map<String, dynamic>? data) async {
    return await http.post(
      Uri.parse(url),
      headers: headers,
      body: data != null ? json.encode(data) : '{}',
    );
  }

  // Get assignments for a teacher
  Future<Map<String, dynamic>> getTeacherAssignments(String teacherId) async {
    return await _request('GET', 'assignments/teacher/$teacherId/');
  }

  // Get assignments for a specific course (optional)
  Future<Map<String, dynamic>> getCourseAssignments(int courseId) async {
    return await _request('GET', 'assignments/course/$courseId/');
  }

  // Get assignment details
  Future<Map<String, dynamic>> getAssignmentDetails(int assignmentId) async {
    return await _request('GET', 'assignments/$assignmentId/detail/');
  }

  // Get assignment submissions
  Future<Map<String, dynamic>> getAssignmentSubmissions(int assignmentId, String teacherId) async {
    return await _request('GET', 'assignments/$assignmentId/submissions/$teacherId/');
  }
}