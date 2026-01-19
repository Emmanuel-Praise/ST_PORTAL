// lib/teacher/services/assignment_service.dart
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:catuc/teacher/screens/course/models/assignment.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/services/auth_service.dart';

class AssignmentService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api';

  final AuthService _authService = AuthService();

  // Generic request methods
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
        try {
          final data = json.decode(utf8.decode(response.bodyBytes));
          return {
            'success': true,
            'data': data,
          };
        } catch (e) {
          return {
            'success': false,
            'error': 'Failed to parse response: $e',
            'statusCode': response.statusCode,
          };
        }
      } else {
        try {
          final errorData = json.decode(utf8.decode(response.bodyBytes));
          return {
            'success': false,
            'error': errorData['error'] ??
                errorData['message'] ??
                'Request failed with status: ${response.statusCode}',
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
      print('❌ API Error: $e');
      return {
        'success': false,
        'error': 'Connection error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> _post(String endpoint, dynamic body) async {
    try {
      final headers = await _authService.getAuthHeaders();
      headers['Content-Type'] = 'application/json';
      
      String url = endpoint.startsWith('http')
          ? endpoint
          : '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');

      print('🌐 POST: $url');
      print('📦 Body: $body');

      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: json.encode(body),
      );

      print('Response status: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          final data = json.decode(utf8.decode(response.bodyBytes));
          return {
            'success': true,
            'data': data,
          };
        } catch (e) {
          return {
            'success': false,
            'error': 'Failed to parse response: $e',
            'statusCode': response.statusCode,
          };
        }
      } else {
        try {
          final errorData = json.decode(utf8.decode(response.bodyBytes));
          return {
            'success': false,
            'error': errorData['error'] ?? 
                errorData['errors'] ??
                errorData['message'] ??
                'Request failed with status: ${response.statusCode}',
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
      print('❌ API Error: $e');
      return {
        'success': false,
        'error': 'Connection error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> _put(String endpoint, dynamic body) async {
    try {
      final headers = await _authService.getAuthHeaders();
      headers['Content-Type'] = 'application/json';
      
      String url = endpoint.startsWith('http')
          ? endpoint
          : '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');

      print('🌐 PUT: $url');
      print('📦 Body: $body');

      final response = await http.put(
        Uri.parse(url),
        headers: headers,
        body: json.encode(body),
      );

      print('Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        try {
          final data = json.decode(utf8.decode(response.bodyBytes));
          return {
            'success': true,
            'data': data,
          };
        } catch (e) {
          return {
            'success': false,
            'error': 'Failed to parse response: $e',
            'statusCode': response.statusCode,
          };
        }
      } else {
        try {
          final errorData = json.decode(utf8.decode(response.bodyBytes));
          return {
            'success': false,
            'error': errorData['error'] ?? 
                errorData['errors'] ??
                errorData['message'] ??
                'Request failed with status: ${response.statusCode}',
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
      print('❌ API Error: $e');
      return {
        'success': false,
        'error': 'Connection error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> _delete(String endpoint) async {
    try {
      final headers = await _authService.getAuthHeaders();
      
      String url = endpoint.startsWith('http')
          ? endpoint
          : '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');

      print('🌐 DELETE: $url');

      final response = await http.delete(
        Uri.parse(url),
        headers: headers,
      );

      print('Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        try {
          final data = json.decode(utf8.decode(response.bodyBytes));
          return {
            'success': true,
            'data': data,
          };
        } catch (e) {
          return {
            'success': false,
            'error': 'Failed to parse response: $e',
            'statusCode': response.statusCode,
          };
        }
      } else {
        try {
          final errorData = json.decode(utf8.decode(response.bodyBytes));
          return {
            'success': false,
            'error': errorData['error'] ??
                errorData['message'] ??
                'Request failed with status: ${response.statusCode}',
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
      print('❌ API Error: $e');
      return {
        'success': false,
        'error': 'Connection error: $e',
      };
    }
  }

  // Get assignments for a course
  Future<Map<String, dynamic>> getCourseAssignments(int courseId, {String? teacherId, String? status}) async {
    String endpoint = 'assignments/course/$courseId/';
    
    final Map<String, String> params = {};
    if (teacherId != null) params['teacher_id'] = teacherId;
    if (status != null) params['status'] = status;
    
    if (params.isNotEmpty) {
      endpoint += '?${Uri(queryParameters: params).query}';
    }
    
    return await _get(endpoint);
  }

  // Create a new assignment
  Future<Map<String, dynamic>> createAssignment(
    int courseId, 
    String teacherId,
    Map<String, dynamic> assignmentData
  ) async {
    return await _post(
      'assignments/create/$courseId/$teacherId/',
      assignmentData,
    );
  }

  // Get assignment details
  Future<Map<String, dynamic>> getAssignmentDetail(int assignmentId, {String? teacherId}) async {
    String endpoint = 'assignments/$assignmentId/';
    
    if (teacherId != null) {
      endpoint += '?teacher_id=$teacherId';
    }
    
    return await _get(endpoint);
  }

  // Update assignment
  Future<Map<String, dynamic>> updateAssignment(
    int assignmentId, 
    String teacherId,
    Map<String, dynamic> assignmentData
  ) async {
    return await _put(
      'assignments/$assignmentId/update/$teacherId/',
      assignmentData,
    );
  }

  // Delete assignment
  Future<Map<String, dynamic>> deleteAssignment(int assignmentId, String teacherId) async {
    return await _delete('assignments/$assignmentId/delete/$teacherId/');
  }

  // Get assignment submissions
  Future<Map<String, dynamic>> getAssignmentSubmissions(int assignmentId, String teacherId, {String? status}) async {
    String endpoint = 'assignments/$assignmentId/submissions/$teacherId/';
    
    if (status != null) {
      endpoint += '?status=$status';
    }
    
    return await _get(endpoint);
  }

  // Grade a submission
  Future<Map<String, dynamic>> gradeSubmission(
    int submissionId, 
    String teacherId,
    Map<String, dynamic> gradeData
  ) async {
    return await _post(
      'assignments/submission/$submissionId/grade/$teacherId/',
      gradeData,
    );
  }

  // Helper methods to fetch data - FIXED VERSION
  Future<List<Assignment>> fetchCourseAssignments(int courseId, {String? teacherId}) async {
    try {
      print('📥 Fetching assignments for course: $courseId');
      
      final response = await getCourseAssignments(courseId, teacherId: teacherId);
      
      print('Response success: ${response['success']}');
      print('Response error: ${response['error']}');
      
      if (response['success'] == true) {
        final data = response['data'];
        
        // Debug: Print the structure
        print('Data type: ${data.runtimeType}');
        if (data != null) {
          print('Data keys: ${data.keys}');
        }
        
        if (data != null && data['assignments'] is List) {
          final assignmentsData = data['assignments'] as List<dynamic>;
          
          print('Found ${assignmentsData.length} assignments');
          
          if (assignmentsData.isNotEmpty) {
            print('First assignment raw: ${assignmentsData[0]}');
            print('First assignment type: ${assignmentsData[0].runtimeType}');
          }
          
          // Parse assignments safely
          final List<Assignment> assignments = [];
          
          for (var item in assignmentsData) {
            try {
              if (item is Map<String, dynamic>) {
                assignments.add(Assignment.fromJson(item));
              } else if (item is Map) {
                // Convert dynamic map to typed map
                final typedMap = Map<String, dynamic>.from(item);
                assignments.add(Assignment.fromJson(typedMap));
              } else {
                print('⚠️ Skipping invalid assignment item: $item (type: ${item.runtimeType})');
              }
            } catch (e, stack) {
              print('❌ Error parsing assignment: $e');
              print('Item: $item');
              print('Stack: $stack');
            }
          }
          
          return assignments;
        } else if (data != null && data['assignments'] == null) {
          print('⚠️ No assignments key found in response');
          print('Available keys: ${data.keys}');
        }
        
        return [];
      } else {
        throw Exception('Failed to load assignments: ${response['error'] ?? "Unknown error"}');
      }
    } catch (e, stack) {
      print('❌ Error in fetchCourseAssignments: $e');
      print('Stack: $stack');
      rethrow;
    }
  }

  // Get single course details
  Future<Map<String, dynamic>> fetchAssignmentDetails(int assignmentId, {String? teacherId}) async {
    final response = await getAssignmentDetail(assignmentId, teacherId: teacherId);
    
    if (response['success'] == true) {
      return response['data'];
    } else {
      throw Exception('Failed to load assignment details: ${response['error']}');
    }
  }
}