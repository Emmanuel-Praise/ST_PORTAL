// lib/teacher/services/marks_service.dart - UPDATED
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:catuc/services/auth_service.dart';
import 'package:http/http.dart' as http;

class MarksService {
  final AuthService _authService = AuthService();
  
  static const String _baseUrl = '${BaseUrl.baseUrl}/api';
  
  Future<Map<String, dynamic>> _request(String method, String endpoint, {Map<String, dynamic>? data}) async {
    try {
      final headers = await _authService.getAuthHeaders();
      headers['Content-Type'] = 'application/json';
      
      String url = endpoint.startsWith('http') 
          ? endpoint 
          : '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');
      
      print('🌐 $method: $url');
      if (data != null) print('📦 Data: $data');
      
      final response = method == 'POST' 
          ? await _makePostRequest(url, headers, data)
          : await _makeGetRequest(url, headers);
      
      print('Response status: ${response.statusCode}');
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final responseData = json.decode(response.body);
        return {
          'success': true,
          'data': responseData,
        };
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
      print('❌ API Error: $e');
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
  
  // ============ CA Methods ============
  
  Future<Map<String, dynamic>> getCourseCAs(int courseId) async {
    return await _request('GET', 'cas/?course_id=$courseId');
  }
  
  Future<Map<String, dynamic>> createCA({
    required int courseId,
    required String title,
    required double totalMarks,
  }) async {
    final teacherId = await _authService.getMatricForMessaging();
    if (teacherId == null) {
      return {'success': false, 'error': 'Teacher ID not found'};
    }
    
    return await _request('POST', 'cas/create/', data: {
      'course': courseId,
      'teacher': teacherId,
      'title': title,
      'total_marks': totalMarks,
    });
  }
  
  Future<Map<String, dynamic>> deleteCA(int caId) async {
    final teacherId = await _authService.getMatricForMessaging();
    if (teacherId == null) {
      return {'success': false, 'error': 'Teacher ID not found'};
    }
    
    return await _request('POST', 'cas/$caId/delete/', data: {
      'teacher_id': teacherId,
    });
  }
  
  Future<Map<String, dynamic>> getCAStudents(int caId) async {
    return await _request('GET', 'cas/$caId/students/');
  }
  
  Future<Map<String, dynamic>> saveCAMarks({
    required int caId,
    required List<Map<String, dynamic>> marks,
  }) async {
    return await _request('POST', 'cas/$caId/marks/save/', data: {
      'marks': marks,
    });
  }
  
  // ============ Exam Methods ============
  
  Future<Map<String, dynamic>> getCourseExams(int courseId, {int? semester, int? year}) async {
    String endpoint = 'exams/?course_id=$courseId';
    if (semester != null) endpoint += '&semester=$semester';
    if (year != null) endpoint += '&year=$year';
    return await _request('GET', endpoint);
  }
  
  Future<Map<String, dynamic>> createExam({
    required int courseId,
    required String examType,
    required String title,
    required int semester,
    required int year,
    required List<Map<String, dynamic>> questions,
  }) async {
    final teacherId = await _authService.getMatricForMessaging();
    if (teacherId == null) {
      return {'success': false, 'error': 'Teacher ID not found'};
    }
    
    return await _request('POST', 'exams/create/', data: {
      'course': courseId,
      'teacher': teacherId,
      'exam_type': examType,
      'title': title,
      'semester': semester,
      'year': year,
      'questions': questions,
    });
  }
  
  Future<Map<String, dynamic>> getExamDetails(int examId) async {
    return await _request('GET', 'exams/$examId/');
  }
  
  Future<Map<String, dynamic>> getExamStudents(int examId) async {
    return await _request('GET', 'exams/$examId/students/');
  }
  
  Future<Map<String, dynamic>> saveExamQuestionMarks({
    required int examId,
    required int questionId,
    required List<Map<String, dynamic>> marks,
  }) async {
    return await _request('POST', 'exams/$examId/questions/$questionId/marks/save/', data: {
      'marks': marks,
    });
  }
  
  Future<Map<String, dynamic>> submitExam(int examId) async {
    final teacherId = await _authService.getMatricForMessaging();
    if (teacherId == null) {
      return {'success': false, 'error': 'Teacher ID not found'};
    }
    
    return await _request('POST', 'exams/$examId/submit/', data: {
      'teacher_id': teacherId,
    });
  }
  
  // ============ Student Methods ============
  
  Future<Map<String, dynamic>> getCourseStudents(int courseId) async {
    return await _request('GET', 'courses/$courseId/students/');
  }
}