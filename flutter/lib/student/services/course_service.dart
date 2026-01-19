// lib/student/services/course_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:catuc/base_url/base_url.dart';
import 'package:catuc/services/auth_service.dart';
import 'package:http/http.dart' as http;


class CourseService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/studcourse';
  final AuthService _authService = AuthService();

  // Get student matricule from auth service
  Future<String?> _getStudentMatricule() async {
    try {
      // Get matricule from auth service (as stored in your auth_service.dart)
      return await _authService.getMatricForMessaging();
    } catch (e) {
      print('❌ Error getting matricule: $e');
      return null;
    }
  }

  // Get all courses for the logged-in student
  Future<Map<String, dynamic>> getStudentCourses() async {
    try {
      // Get student matricule
      final matricule = await _getStudentMatricule();
      if (matricule == null || matricule.isEmpty) {
        throw Exception('Student matricule not found. Please login again.');
      }

      print('📚 Fetching courses for matricule: $matricule');

      // Make request with matricule as query parameter
      final response = await http.get(
        Uri.parse('$_baseUrl/courses/').replace(
          queryParameters: {'matricule': matricule},
        ),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data;
      } else {
        throw _handleError(response);
      }
    } on SocketException {
      throw Exception('No internet connection. Please check your network.');
    } on HttpException {
      throw Exception('Server error. Please try again later.');
    } on FormatException {
      throw Exception('Invalid response from server.');
    } catch (e) {
      throw Exception('Failed to load courses: ${e.toString()}');
    }
  }

  // Get detailed information for a specific course
  Future<Map<String, dynamic>> getCourseDetail(int courseId) async {
    try {
      // Get student matricule
      final matricule = await _getStudentMatricule();
      if (matricule == null || matricule.isEmpty) {
        throw Exception('Student matricule not found');
      }

      print('📖 Getting course $courseId for matricule: $matricule');

      // Make request with matricule as query parameter
      final response = await http.get(
        Uri.parse('$_baseUrl/courses/$courseId/').replace(
          queryParameters: {'matricule': matricule},
        ),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      print('Course detail response: ${response.statusCode}');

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
      throw Exception('Failed to load course details: ${e.toString()}');
    }
  }

  // Search courses
  Future<Map<String, dynamic>> searchCourses(String query) async {
    try {
      if (query.length < 2) {
        return {'success': true, 'count': 0, 'courses': []};
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/search/').replace(
          queryParameters: {'q': query},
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
      throw Exception('Search failed: ${e.toString()}');
    }
  }

  // Check API status
Future<bool> checkApiStatus() async {
  try {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/status/'),
          headers: {'Content-Type': 'application/json'},
        )
        .timeout(const Duration(seconds: 5)); // ✅ apply timeout here

    return response.statusCode == 200;
  } on TimeoutException catch (_) {
    print('⏱️ API status check timed out');
    return false;
  } catch (e) {
    print('❌ API status check failed: $e');
    return false;
  }
}

  // Test connection with specific student
Future<bool> testConnectionWithStudent() async {
  try {
    final matricule = await _getStudentMatricule();
    if (matricule == null) return false;

    final response = await http
        .get(
          Uri.parse('$_baseUrl/courses/').replace(
            queryParameters: {'matricule': 'TEST'}, // Use test or actual matricule
          ),
          headers: {'Content-Type': 'application/json'},
        )
        .timeout(const Duration(seconds: 10)); // ✅ apply timeout here

    print('Connection test response: ${response.statusCode}');
    return true; // Even if error, connection worked
  } on TimeoutException catch (_) {
    print('⏱️ Connection test timed out');
    return false;
  } catch (e) {
    print('❌ Connection test failed: $e');
    return false;
  }
}

  // Helper method to handle HTTP errors
  String _handleError(http.Response response) {
    try {
      final errorData = json.decode(response.body);
      final errorMessage = errorData['error'] ?? 'Request failed';
      print('❌ Server error: $errorMessage');
      return errorMessage;
    } catch (_) {
      print('❌ Unknown error: ${response.statusCode}');
      return 'Request failed with status ${response.statusCode}';
    }
  }
}