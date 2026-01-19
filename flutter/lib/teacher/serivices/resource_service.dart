// lib/teacher/services/resource_service.dart
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:catuc/teacher/screens/course/models/resource.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/services/auth_service.dart';


class ResourceService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api';

  final AuthService _authService = AuthService();

  // Generic GET request
  Future<Map<String, dynamic>> _get(String endpoint) async {
    try {
      final headers = await _authService.getAuthHeaders();
      
      String url = endpoint.startsWith('http')
          ? endpoint
          : '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');

      print('🌐 GET: $url');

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
      print('❌ API Error: $e');
      return {
        'success': false,
        'error': 'Connection error: $e',
      };
    }
  }

  // Generic POST request (for multipart/form-data with files)
  Future<Map<String, dynamic>> _postMultipart(
    String endpoint, 
    Map<String, dynamic> data, 
    String filePath,
  ) async {
    try {
      final headers = await _authService.getAuthHeaders();
      
      String url = endpoint.startsWith('http')
          ? endpoint
          : '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');

      print('🌐 POST Multipart: $url');
      print('📦 Data: $data');
      print('📁 File: $filePath');

      var request = http.MultipartRequest('POST', Uri.parse(url));
      
      // Add headers
      request.headers.addAll(headers);
      
      // Add file
      request.files.add(await http.MultipartFile.fromPath('file', filePath));
      
      // Add other fields
      data.forEach((key, value) {
        if (value != null) {
          request.fields[key] = value.toString();
        }
      });

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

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
            'error': errorData['error'] ?? 'Upload failed',
            'statusCode': response.statusCode,
          };
        } catch (e) {
          return {
            'success': false,
            'error': 'Upload failed with status: ${response.statusCode}',
            'statusCode': response.statusCode,
          };
        }
      }
    } catch (e) {
      print('❌ Multipart API Error: $e');
      return {
        'success': false,
        'error': 'Connection error: $e',
      };
    }
  }

  // Generic POST request (for JSON data)
  Future<Map<String, dynamic>> _postJson(
    String endpoint, 
    Map<String, dynamic> data,
  ) async {
    try {
      final headers = await _authService.getAuthHeaders();
      headers['Content-Type'] = 'application/json';
      
      String url = endpoint.startsWith('http')
          ? endpoint
          : '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');

      print('🌐 POST JSON: $url');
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
      print('❌ JSON API Error: $e');
      return {
        'success': false,
        'error': 'Connection error: $e',
      };
    }
  }

  // Generic DELETE request
  Future<Map<String, dynamic>> _delete(String endpoint) async {
    try {
      final headers = await _authService.getAuthHeaders();
      
      String url = endpoint.startsWith('http')
          ? endpoint
          : '$_baseUrl/$endpoint'.replaceAll(RegExp(r'(?<!:)/+'), '/');

      print('🌐 DELETE: $url');

      final response = await http.delete(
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
            'error': errorData['error'] ?? 'Delete failed',
            'statusCode': response.statusCode,
          };
        } catch (e) {
          return {
            'success': false,
            'error': 'Delete failed with status: ${response.statusCode}',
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

  // Get resources for a course
  Future<Map<String, dynamic>> getCourseResources(int courseId, {String? type}) async {
    String endpoint = 'resources/course/$courseId/';
    
    if (type != null) {
      endpoint += '?type=$type';
    }
    
    return await _get(endpoint);
  }

  // Create a file resource
  Future<Map<String, dynamic>> createFileResource(
    int courseId, 
    String teacherId,  // String like "TE-1111"
    Map<String, dynamic> resourceData,
    String filePath,
  ) async {
    return await _postMultipart(
      'resources/create/$courseId/$teacherId/',
      resourceData,
      filePath,
    );
  }

  // Create a video resource
  Future<Map<String, dynamic>> createVideoResource(
    int courseId, 
    String teacherId,  // String like "TE-1111"
    Map<String, dynamic> videoData,
  ) async {
    return await _postJson(
      'resources/create/video/$courseId/$teacherId/',
      videoData,
    );
  }

  // Get resource details
  Future<Map<String, dynamic>> getResourceDetail(int resourceId) async {
    return await _get('resources/$resourceId/');
  }

  // Delete resource
  Future<Map<String, dynamic>> deleteResource(int resourceId, String teacherId) async {
    return await _delete('resources/$resourceId/delete/$teacherId/');
  }

  // Helper methods to fetch data
  Future<List<CourseResource>> fetchCourseResources(int courseId, {String? type}) async {
    final response = await getCourseResources(courseId, type: type);
    
    if (response['success'] == true) {
      final data = response['data'];
      if (data != null && data['resources'] is List) {
        final resourcesData = data['resources'] as List<dynamic>;
        return resourcesData
            .where((item) => item is Map<String, dynamic>)
            .map((json) => CourseResource.fromJson(json as Map<String, dynamic>))
            .toList();
      }
      return [];
    } else {
      throw Exception('Failed to load resources: ${response['error']}');
    }
  }

  Future<Map<String, dynamic>> fetchResourceDetails(int resourceId) async {
    final response = await getResourceDetail(resourceId);
    
    if (response['success'] == true) {
      return response['data'];
    } else {
      throw Exception('Failed to load resource details: ${response['error']}');
    }
  }
}