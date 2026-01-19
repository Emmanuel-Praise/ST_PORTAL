// lib/teacher/services/attendance_service.dart
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/services/auth_service.dart';
import '../screens/course/models/attendance.dart';

class AttendanceService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/attendance';
  final AuthService _authService = AuthService();

  // Generic GET request
  Future<Map<String, dynamic>> _get(String endpoint) async {
    try {
      final headers = await _authService.getAuthHeaders();
      
      String url = endpoint.startsWith('http')
          ? endpoint
          : '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');

      print('🌐 GET Attendance: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );

      print('Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes));
        return {
          'success': true,
          'data': data,
        };
      } else {
        try {
          final errorData = json.decode(utf8.decode(response.bodyBytes));
          return {
            'success': false,
            'error': errorData['error'] ?? 'Request failed',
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
      print('❌ Attendance API Error: $e');
      return {
        'success': false,
        'error': 'Connection error: $e',
      };
    }
  }

  // Generic POST request
  Future<Map<String, dynamic>> _postJson(String endpoint, Map<String, dynamic> data) async {
    try {
      final headers = await _authService.getAuthHeaders();
      headers['Content-Type'] = 'application/json';
      
      String url = endpoint.startsWith('http')
          ? endpoint
          : '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');

      print('🌐 POST Attendance: $url');
      print('📦 Data: $data');

      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: json.encode(data),
      );

      print('Response status: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = json.decode(utf8.decode(response.bodyBytes));
        return {
          'success': true,
          'data': responseData,
        };
      } else {
        try {
          final errorData = json.decode(utf8.decode(response.bodyBytes));
          return {
            'success': false,
            'error': errorData['error'] ?? 'Request failed',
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
      print('❌ Attendance API Error: $e');
      return {
        'success': false,
        'error': 'Connection error: $e',
      };
    }
  }

  // Get students for a course grouped by department
  Future<Map<String, dynamic>> getCourseStudents(int courseId) async {
    return await _get('course/$courseId/students/');
  }

  // Create attendance record
  Future<Map<String, dynamic>> createAttendance(
    int courseId, 
    String teacherId,
    DateTime date,
    List<Map<String, dynamic>> attendances,
  ) async {
    return await _postJson(
      'create/$courseId/$teacherId/',
      {
        'date': date.toIso8601String().split('T')[0],
        'attendances': attendances,
      },
    );
  }

  // Get attendance records for a course
  Future<Map<String, dynamic>> getAttendanceRecords(int courseId) async {
    return await _get('course/$courseId/records/');
  }

  // Get attendance details for a specific record
  Future<Map<String, dynamic>> getAttendanceDetails(int recordId) async {
    return await _get('record/$recordId/');
  }

  // Get attendance summary
  Future<Map<String, dynamic>> getAttendanceSummary(int courseId) async {
    return await _get('summary/$courseId/');
  }

  // Helper methods to fetch data
  Future<Map<String, List<Map<String, dynamic>>>> fetchCourseStudents(int courseId) async {
    final response = await getCourseStudents(courseId);
    
    if (response['success'] == true) {
      final data = response['data'];
      if (data != null && data['departments'] is List) {
        final departmentsData = data['departments'] as List<dynamic>;
        
        Map<String, List<Map<String, dynamic>>> result = {};
        for (var deptData in departmentsData) {
          final deptName = deptData['department'];
          final students = deptData['students'] as List<dynamic>;
          
          result[deptName] = students.map((student) {
            return {
              'id': student['id'],
              'matricule': student['matricule'],
              'name': student['name'],
              'department': deptName,
            };
          }).toList();
        }
        
        return result;
      }
      return {};
    } else {
      throw Exception('Failed to load students: ${response['error']}');
    }
  }

  Future<List<AttendanceRecord>> fetchAttendanceRecords(int courseId) async {
    final response = await getAttendanceRecords(courseId);
    
    if (response['success'] == true) {
      final data = response['data'];
      if (data != null && data['attendance_records'] is List) {
        final recordsData = data['attendance_records'] as List<dynamic>;
        return recordsData
            .map((json) => AttendanceRecord.fromJson(json as Map<String, dynamic>))
            .toList();
      }
      return [];
    } else {
      throw Exception('Failed to load attendance records: ${response['error']}');
    }
  }

  Future<Map<String, dynamic>> fetchAttendanceDetails(int recordId) async {
    final response = await getAttendanceDetails(recordId);
    
    if (response['success'] == true) {
      return response['data'];
    } else {
      throw Exception('Failed to load attendance details: ${response['error']}');
    }
  }
}