// lib/student/services/materials_service.dart - FIXED
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/services/auth_service.dart';

class MaterialsService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/studcourse';
  
  // Fetch course resources
  static Future<Map<String, dynamic>> getCourseResources(int courseId) async {
    try {
      // Use AuthService to get auth headers and matricule
      final authService = AuthService();
      final headers = await authService.getAuthHeaders();
      final matricule = await authService.getMatricForMessaging();
      
      if (matricule == null || matricule.isEmpty) {
        throw Exception('Matricule not found. Please login again.');
      }
      
      print('📚 Fetching resources for course $courseId, student $matricule');
      
      final response = await http.get(
        Uri.parse('$_baseUrl/courses/$courseId/resources/?matricule=$matricule'),
        headers: headers,
      );
      
      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Failed to fetch course resources');
      }
    } catch (e) {
      print('❌ Error in getCourseResources: $e');
      rethrow;
    }
  }
  
  // Get download URL for a resource
  static Future<Map<String, dynamic>> getDownloadInfo(int resourceId) async {
    try {
      final authService = AuthService();
      final headers = await authService.getAuthHeaders();
      final matricule = await authService.getMatricForMessaging();
      
      if (matricule == null || matricule.isEmpty) {
        throw Exception('Matricule not found. Please login again.');
      }
      
      final response = await http.get(
        Uri.parse('$_baseUrl/resources/$resourceId/download/?matricule=$matricule'),
        headers: headers,
      );
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Failed to get download info');
      }
    } catch (e) {
      print('❌ Error in getDownloadInfo: $e');
      rethrow;
    }
  }
  
  // Helper to get icon based on resource type
  static Map<String, dynamic> getResourceIcon(String iconName, String resourceType) {
    final iconMap = {
      'video': {'icon': Icons.play_circle_fill_rounded, 'color': Colors.red.shade600},
      'link': {'icon': Icons.link_rounded, 'color': Colors.green.shade600},
      'document': {'icon': Icons.description_rounded, 'color': Colors.blue.shade700},
      'pdf': {'icon': Icons.picture_as_pdf_rounded, 'color': Colors.red.shade800},
      'presentation': {'icon': Icons.slideshow_rounded, 'color': Colors.orange.shade800},
      'spreadsheet': {'icon': Icons.table_chart_rounded, 'color': Colors.green.shade800},
      'archive': {'icon': Icons.archive_rounded, 'color': Colors.brown.shade600},
      'image': {'icon': Icons.image_rounded, 'color': Colors.purple.shade600},
      'code': {'icon': Icons.code_rounded, 'color': Colors.blueGrey.shade600},
      'file': {'icon': Icons.insert_drive_file_rounded, 'color': Colors.grey.shade600},
    };
    
    // First try iconName, then resourceType
    if (iconMap.containsKey(iconName)) {
      return iconMap[iconName]!;
    } else if (iconMap.containsKey(resourceType)) {
      return iconMap[resourceType]!;
    }
    
    return {'icon': Icons.insert_drive_file_rounded, 'color': Colors.grey.shade600};
  }
}