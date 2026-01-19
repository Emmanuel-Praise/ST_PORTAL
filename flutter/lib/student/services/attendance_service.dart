// lib/student/services/attendance_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:catuc/base_url/base_url.dart';
import 'package:catuc/services/auth_service.dart';
import 'package:http/http.dart' as http;


class AttendanceService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/studcourse';
  final AuthService _authService = AuthService();

  // Get student matricule
  Future<String?> _getStudentMatricule() async {
    try {
      return await _authService.getMatricForMessaging();
    } catch (e) {
      print('❌ Error getting matricule: $e');
      return null;
    }
  }

  // Get attendance for a specific course
  Future<Map<String, dynamic>> getCourseAttendance(int courseId) async {
    try {
      final matricule = await _getStudentMatricule();
      if (matricule == null || matricule.isEmpty) {
        throw Exception('Student matricule not found');
      }

      print('📊 Fetching attendance for course: $courseId, student: $matricule');

      final response = await http.get(
        Uri.parse('$_baseUrl/courses/$courseId/attendance/').replace(
          queryParameters: {'matricule': matricule},
        ),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      print('Attendance response status: ${response.statusCode}');
      print('Attendance response body: ${response.body}');

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw _handleError(response);
      }
    } on SocketException {
      throw Exception('No internet connection');
    } on HttpException {
      throw Exception('Server error');
    } on FormatException {
      throw Exception('Invalid response format');
    } catch (e) {
      throw Exception('Failed to load attendance: ${e.toString()}');
    }
  }

  // Get detailed attendance statistics
  Future<Map<String, dynamic>> getAttendanceStats(int courseId) async {
    try {
      final matricule = await _getStudentMatricule();
      if (matricule == null || matricule.isEmpty) {
        throw Exception('Student matricule not found');
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/courses/$courseId/attendance/stats/').replace(
          queryParameters: {'matricule': matricule},
        ),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw Exception('Failed to load attendance statistics: ${e.toString()}');
    }
  }

  // Helper to handle errors
  String _handleError(http.Response response) {
    try {
      final errorData = json.decode(response.body);
      return errorData['error'] ?? 'Request failed with status ${response.statusCode}';
    } catch (_) {
      return 'Request failed with status ${response.statusCode}';
    }
  }
}