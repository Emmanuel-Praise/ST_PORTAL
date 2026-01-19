// lib/student/services/studpage_service.dart
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/services/auth_service.dart';

class StudpageService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/studpage'; 
  static const String _eventsBaseUrl = '${BaseUrl.baseUrl}/api/events';
  final AuthService authService;

  StudpageService(this.authService);

  // Get dashboard data
  Future<Map<String, dynamic>> getDashboardData() async {
    try {
      final matric = await authService.getMatricForMessaging();
      final token = await authService.getToken();

      if (matric == null || token == null) {
        throw Exception('User not logged in');
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/dashboard/?student_id=$matric'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data;
      } else {
        throw Exception('Failed to load dashboard data: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in getDashboardData: $e');
      rethrow;
    }
  }

  // Get timetable
  Future<Map<String, dynamic>> getTimetable() async {
    try {
      final matric = await authService.getMatricForMessaging();
      final token = await authService.getToken();

      if (matric == null || token == null) {
        throw Exception('User not logged in');
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/timetable/?student_id=$matric'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load timetable: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in getTimetable: $e');
      rethrow;
    }
  }

   Future<Map<String, dynamic>> getCoursesForReport() async {
    try {
      final matric = await authService.getMatricForMessaging();
      final token = await authService.getToken();

      if (matric == null || token == null) {
        throw Exception('User not logged in');
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/reports/courses/?student_id=$matric'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load courses: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in getCoursesForReport: $e');
      rethrow;
    }
  }

  // Create report
  Future<Map<String, dynamic>> createReport({
    required String title,
    required String description,
    required String reportType,
    String? courseId,
    String? teacherId,
    String? facility,
    int priority = 3,
    List<String>? attachmentPaths,
  }) async {
    try {
      final matric = await authService.getMatricForMessaging();
      final token = await authService.getToken();

      if (matric == null || token == null) {
        throw Exception('User not logged in');
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/reports/create/'),
      );

      request.headers['Authorization'] = 'Token $token';

      // Add form fields
      request.fields['student_id'] = matric;
      request.fields['title'] = title;
      request.fields['description'] = description;
      request.fields['report_type'] = reportType;
      request.fields['priority'] = priority.toString();

      if (courseId != null) request.fields['course_id'] = courseId;
      if (teacherId != null) request.fields['teacher_id'] = teacherId;
      if (facility != null) request.fields['facility'] = facility;

      // Add attachments
      if (attachmentPaths != null) {
        for (var path in attachmentPaths) {
          request.files.add(await http.MultipartFile.fromPath(
            'attachments',
            path,
          ));
        }
      }

      var response = await http.Response.fromStream(await request.send());

      if (response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to create report: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in createReport: $e');
      rethrow;
    }
  }

  // Get student reports
  Future<Map<String, dynamic>> getStudentReports({String? status}) async {
    try {
      final matric = await authService.getMatricForMessaging();
      final token = await authService.getToken();

      if (matric == null || token == null) {
        throw Exception('User not logged in');
      }

      String url = '$_baseUrl/reports/?student_id=$matric';
      if (status != null) {
        url += '&status=$status';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load reports: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in getStudentReports: $e');
      rethrow;
    }
  }

  // Get upcoming events
  Future<Map<String, dynamic>> getUpcomingEvents() async {
    try {
      final matric = await authService.getMatricForMessaging();
      final token = await authService.getToken();

      if (matric == null || token == null) {
        throw Exception('User not logged in');
      }

      final response = await http.get(
        Uri.parse('$_eventsBaseUrl/events/upcoming/?student_id=$matric'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load events: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in getUpcomingEvents: $e');
      rethrow;
    }
  }
}