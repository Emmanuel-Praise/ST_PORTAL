// lib/student/services/ca_marks_service.dart - FIXED (Complete)
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/services/auth_service.dart';

class CAMarksService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/studcourse';
  
  // Fetch CA marks for a specific course
  static Future<Map<String, dynamic>> getCAMarks(int courseId) async {
    try {
      // Create an instance of AuthService
      final authService = AuthService();
      
      // Get matricule using AuthService method
      final matricule = await authService.getMatricForMessaging();
      
      if (matricule == null || matricule.isEmpty) {
        throw Exception('Matricule not found. Please login again.');
      }
      
      print('📊 Fetching CA marks for course $courseId, student $matricule');
      
      // Get auth headers from AuthService
      final headers = await authService.getAuthHeaders();
      
      final response = await http.get(
        Uri.parse('$_baseUrl/courses/$courseId/ca-marks/?matricule=$matricule'),
        headers: headers,
      );
      
      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Failed to fetch CA marks');
      }
    } catch (e) {
      print('❌ Error in getCAMarks: $e');
      rethrow;
    }
  }
  
  // Helper method to parse date
  static DateTime parseDate(String dateString) {
    try {
      return DateTime.parse(dateString);
    } catch (e) {
      return DateTime.now();
    }
  }
}