// lib/student/services/assignment_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:catuc/base_url/base_url.dart';
import 'package:catuc/services/auth_service.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';


class AssignmentService {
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

  // Get assignments for a specific course
  Future<Map<String, dynamic>> getCourseAssignments(int courseId) async {
    try {
      final matricule = await _getStudentMatricule();
      if (matricule == null || matricule.isEmpty) {
        throw Exception('Student matricule not found');
      }

      print('📝 Fetching assignments for course: $courseId, student: $matricule');

      final response = await http.get(
        Uri.parse('$_baseUrl/courses/$courseId/assignments/').replace(
          queryParameters: {'matricule': matricule},
        ),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      print('Assignments response status: ${response.statusCode}');
      print('Assignments response body: ${response.body}');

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
      throw Exception('Failed to load assignments: ${e.toString()}');
    }
  }

  // Get assignment details
  Future<Map<String, dynamic>> getAssignmentDetail(int assignmentId) async {
    try {
      final matricule = await _getStudentMatricule();
      if (matricule == null || matricule.isEmpty) {
        throw Exception('Student matricule not found');
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/assignments/$assignmentId/').replace(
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
      throw Exception('Failed to load assignment details: ${e.toString()}');
    }
  }

  // Submit assignment (with file upload)
  Future<Map<String, dynamic>> submitAssignment({
    required int assignmentId,
    required String submissionText,
    String? filePath,
  }) async {
    try {
      final matricule = await _getStudentMatricule();
      if (matricule == null || matricule.isEmpty) {
        throw Exception('Student matricule not found');
      }

      // Create multipart request
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/assignments/$assignmentId/submit/'),
      );

      // Add form fields
      request.fields['matricule'] = matricule;
      if (submissionText.isNotEmpty) {
        request.fields['submission_text'] = submissionText;
      }

      // Add file if provided
      if (filePath != null && filePath.isNotEmpty) {
        final file = await http.MultipartFile.fromPath(
          'file',
          filePath,
          contentType: MediaType('application', 'octet-stream'),
        );
        request.files.add(file);
      }

      // Get auth headers
      final token = await _authService.getToken();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Token $token';
      }

      // Send request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw Exception('Failed to submit assignment: ${e.toString()}');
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