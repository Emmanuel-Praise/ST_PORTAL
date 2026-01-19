// lib/services/profile_service.dart
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ProfileService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/profiles';

  Future<Map<String, String>> _getHeaders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null || token.isEmpty) {
        throw Exception('No authentication token');
      }
      
      return {
        'Content-Type': 'application/json',
        'Authorization': 'Token $token',
      };
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getStudentProfile(String matricule) async {
    try {
      final headers = await _getHeaders();
      final url = '$_baseUrl/student/$matricule/profile/';
      
      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return data['profile'];
        }
      }
      return null;
    } catch (e) {
      print('❌ Error getting student profile: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getTeacherProfile(String teacherId) async {
    try {
      final headers = await _getHeaders();
      final url = '$_baseUrl/teacher/$teacherId/profile/';
      
      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return {
            'profile': data['profile'],
            'teacher': data['teacher'],
          };
        }
      }
      return null;
    } catch (e) {
      print('❌ Error getting teacher profile: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getUserProfile(String userId, String role) async {
    if (role == 'student') {
      // For students, we need to get their matricule first
      // This is a simplified approach - you may need to adjust based on your data
      return await getStudentProfile(userId);
    } else if (role == 'teacher') {
      return await getTeacherProfile(userId);
    }
    return null;
  }
}