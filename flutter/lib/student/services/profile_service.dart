// lib/services/profile_service.dart - UPDATED VERSION
import 'dart:convert';
import 'dart:io';
import 'package:catuc/base_url/base_url.dart';
import 'package:catuc/services/auth_service.dart';
import 'package:http/http.dart' as http;


class StudentProfileService {
  static const String baseUrl = '${BaseUrl.baseUrl}/api';
  
  // Create an instance of AuthService
  static final AuthService _authService = AuthService();

  // Get auth token from FlutterSecureStorage via AuthService
  static Future<String?> _getToken() async {
    return await _authService.getToken();
  }

  // Get auth headers
  static Future<Map<String, String>> _getHeaders() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  // Get multipart headers for file upload
  static Future<Map<String, String>> _getMultipartHeaders() async {
    final token = await _getToken();
    return {
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  // Upload profile photo
  static Future<Map<String, dynamic>> uploadProfilePhoto(
    String matricule, 
    File image
  ) async {
    try {
      print('📤 Uploading photo for $matricule');
      
      // Get token
      final token = await _getToken();
      if (token == null) {
        throw Exception('Please login first');
      }
      
      // Create request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/profiles/student/$matricule/photo/'),
      );
      
      // Add headers
      request.headers['Authorization'] = 'Token $token';
      
      // Add file
      request.files.add(
        await http.MultipartFile.fromPath(
          'profile_photo',
          image.path,
          filename: 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg',
        ),
      );
      
      // Send and get response
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      
      print('📥 Response: ${response.statusCode}');
      print('📥 Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Photo uploaded successfully');
        return data;
      } else {
        final error = json.decode(response.body);
        throw Exception(error['error'] ?? 'Failed to upload photo');
      }
      
    } catch (e) {
      print('❌ Upload error: $e');
      rethrow;
    }
  }

  // Get student profile
  static Future<Map<String, dynamic>> getStudentProfile(String matricule) async {
    try {
      final headers = await _getHeaders();
      
      final response = await http.get(
        Uri.parse('$baseUrl/profiles/student/$matricule/profile/'),
        headers: headers,
      );
      
      print('📥 Profile response: ${response.statusCode}');
      print('📥 Profile body: ${response.body}');
      
      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return jsonResponse['profile'];
      } else {
        final error = json.decode(response.body);
        throw Exception(error['error'] ?? 'Failed to load profile');
      }
    } catch (e) {
      print('❌ Get profile error: $e');
      rethrow;
    }
  }

  // Update student profile
  static Future<Map<String, dynamic>> updateStudentProfile(
    String matricule,
    Map<String, dynamic> data,
  ) async {
    try {
      final headers = await _getHeaders();
      
      print('📤 Updating profile for $matricule');
      print('📤 Update data: $data');
      
      final response = await http.post(
        Uri.parse('$baseUrl/profiles/student/$matricule/update/'),
        headers: headers,
        body: json.encode(data),
      );
      
      print('📥 Update response: ${response.statusCode}');
      print('📥 Update body: ${response.body}');
      
      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return jsonResponse['profile'];
      } else {
        final error = json.decode(response.body);
        throw Exception(error['error'] ?? 'Failed to update profile');
      }
    } catch (e) {
      print('❌ Update profile error: $e');
      rethrow;
    }
  }

  // Change password
  static Future<void> changePassword(
    String matricule,
    String currentPassword,
    String newPassword,
    String confirmPassword,
  ) async {
    try {
      final headers = await _getHeaders();
      
      final response = await http.post(
        Uri.parse('$baseUrl/profiles/student/$matricule/change-password/'),
        headers: headers,
        body: json.encode({
          'current_password': currentPassword,
          'new_password': newPassword,
          'confirm_password': confirmPassword,
        }),
      );
      
      if (response.statusCode == 200) {
        return;
      } else {
        final error = json.decode(response.body);
        throw Exception(error['error'] ?? 'Failed to change password');
      }
    } catch (e) {
      rethrow;
    }
  }
}