
import 'dart:convert';
import 'dart:io';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/student.dart';

class ApiService {
  // For Windows Desktop & Android Emulator
  static const String baseUrl = '${BaseUrl.baseUrl}'; // REMOVED /api/auth from base URL
  
  static const Duration timeoutDuration = Duration(seconds: 30);
  
  // Debug logging function
  static void _logRequest(String method, String endpoint, dynamic data) {
    if (kDebugMode) {
      print('=== API Request ===');
      print('Method: $method');
      print('URL: $baseUrl$endpoint');
      if (data != null && data is Map) {
        final logData = Map<String, dynamic>.from(data);
        if (logData.containsKey('password')) logData['password'] = '***';
        if (logData.containsKey('confirm_password')) logData['confirm_password'] = '***';
        print('Data: $logData');
      } else {
        print('Data: $data');
      }
      print('===================');
    }
  }
  
  static void _logResponse(String method, String endpoint, int statusCode, dynamic response) {
    if (kDebugMode) {
      print('=== API Response ===');
      print('Method: $method');
      print('URL: $baseUrl$endpoint');
      print('Status Code: $statusCode');
      print('Response: $response');
      print('====================');
    }
  }
  
  // Headers for requests
  static Map<String, String> getHeaders({String? token}) {
    Map<String, String> headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Token $token';
    }
    
    return headers;
  }
  
  // ========== NEW REGISTRATION ENDPOINTS ==========
  
  // 1. Check if matricule exists in pre-registered list
  static Future<Map<String, dynamic>> checkMatricule(String matricule) async {
    final endpoint = '/api/auth/check-matricule/'; // FIXED: Added /api/auth/
    final data = {'matricule': matricule.toUpperCase()};
    
    _logRequest('POST', endpoint, data);
    
    try {
      final response = await http.post(
        Uri.parse('$baseUrl$endpoint'),
        headers: getHeaders(),
        body: jsonEncode(data),
      ).timeout(timeoutDuration);
      
      final responseBody = response.statusCode == 200 ? jsonDecode(response.body) : null;
      _logResponse('POST', endpoint, response.statusCode, responseBody);
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'exists': responseBody?['exists'] ?? false,
          'registered': responseBody?['registered'] ?? false,
          'matricule': responseBody?['matricule'] ?? matricule,
          'faculty_code': responseBody?['faculty_code'] ?? '',
          'department_code': responseBody?['department_code'] ?? '',
          'level': responseBody?['level'] ?? '100',
          'message': responseBody?['message'] ?? 'Matricule verification complete',
        };
      } else if (response.statusCode == 400) {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'error': errorData['error'] ?? 'Verification failed',
          'exists': false,
          'registered': false,
          'matricule': matricule,
        };
      } else {
        return {
          'success': false,
          'error': 'Server error: ${response.statusCode}',
          'exists': false,
          'registered': false,
          'matricule': matricule,
        };
      }
    } on SocketException {
      return {
        'success': false,
        'error': 'No internet connection. Please check your network.',
        'exists': false,
        'registered': false,
        'matricule': matricule,
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'error': 'Could not connect to server: $e\nMake sure Django server is running on port 8080.',
        'exists': false,
        'registered': false,
        'matricule': matricule,
      };
    } on FormatException {
      return {
        'success': false,
        'error': 'Invalid server response. Check server configuration.',
        'exists': false,
        'registered': false,
        'matricule': matricule,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Unexpected error: ${e.toString()}',
        'exists': false,
        'registered': false,
        'matricule': matricule,
      };
    }
  }

  // 2. Register student (NO PASSWORD in request)
static Future<Map<String, dynamic>> registerStudent(Student student) async {
  try {
    final url = Uri.parse('${baseUrl}/api/auth/register-student/');
    
    print('📡 Registration URL: $url');
    
    // Prepare data - only send matricule for old students
    Map<String, dynamic> registrationData = student.toJson();
    
    print('📡 Registration Data: $registrationData');
    
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: json.encode(registrationData),
    );
    
    print('📡 Registration Response Status: ${response.statusCode}');
    print('📡 Registration Response Body: ${response.body}');
    
    if (response.statusCode == 201) {
      final data = json.decode(response.body);
      return {
        'success': true,
        'message': data['message'] ?? 'Registration successful',
        'status': data['status'],
        'matricule': data['matricule'],
        'request_id': data['request_id'],
      };
    } else if (response.statusCode == 400) {
      final data = json.decode(response.body);
      return {
        'success': false,
        'message': data['error'] ?? data['message'] ?? 'Registration failed',
      };
    } else {
      return {
        'success': false,
        'message': 'Server error: ${response.statusCode}',
      };
    }
  } catch (e) {
    print('❌ Registration error: $e');
    return {
      'success': false,
      'message': 'Network error: ${e.toString()}',
    };
  }
}

  // 3. Login student (uses matricule + received password)
  static Future<Map<String, dynamic>> loginStudent(String matricule, String password) async {
    final endpoint = '/api/auth/login-student/'; // FIXED: Added /api/auth/
    final data = {
      'matricule': matricule.toUpperCase(),
      'password': password,
    };
    
    _logRequest('POST', endpoint, {'matricule': matricule, 'password': '***'});
    
    try {
      final response = await http.post(
        Uri.parse('$baseUrl$endpoint'),
        headers: getHeaders(),
        body: jsonEncode(data),
      ).timeout(timeoutDuration);
      
      final responseBody = response.body.isNotEmpty ? jsonDecode(response.body) : {};
      _logResponse('POST', endpoint, response.statusCode, {
        'token': responseBody.containsKey('token') ? '***' : 'No token',
        'matricule': responseBody['user']?['matricule'],
        'status': responseBody['user']?['status'],
      });
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': responseBody,
          'message': 'Login successful',
          'token': responseBody['token'],
          'user': {
            'id': responseBody['user']?['id'],
            'matricule': responseBody['user']?['matricule'],
            'email': responseBody['user']?['email'],
            'first_name': responseBody['user']?['first_name'],
            'last_name': responseBody['user']?['last_name'],
            'role': responseBody['user']?['role'],
            'status': responseBody['user']?['status'],
          },
        };
      } else if (response.statusCode == 400 || response.statusCode == 401) {
        String errorMessage = 'Invalid credentials';
        if (responseBody.containsKey('error')) {
          errorMessage = responseBody['error'];
        }
        
        return {
          'success': false,
          'data': responseBody,
          'message': errorMessage,
        };
      } else if (response.statusCode == 403) {
        return {
          'success': false,
          'data': responseBody,
          'message': responseBody['message'] ?? 'Account is not active',
          'status': responseBody['status'] ?? 'PENDING',
        };
      } else {
        return {
          'success': false,
          'data': responseBody,
          'message': 'Login failed: ${response.statusCode}',
        };
      }
    } on SocketException {
      return {
        'success': false,
        'data': null,
        'message': 'No internet connection',
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Could not connect to server: $e',
      };
    } on FormatException {
      return {
        'success': false,
        'data': null,
        'message': 'Invalid server response',
      };
    } catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Unexpected error: ${e.toString()}',
      };
    }
  }

  // 4. Get faculties list
  static Future<List<Map<String, dynamic>>> getFaculties() async {
    final endpoint = '/api/auth/faculties-list/'; // FIXED: Added /api/auth/
    _logRequest('GET', endpoint, null);
    
    try {
      final response = await http.get(
        Uri.parse('$baseUrl$endpoint'),
        headers: getHeaders(),
      ).timeout(timeoutDuration);

      print('📡 Faculties Response Status: ${response.statusCode}');
      print('📡 Faculties Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        print('✅ Faculties Data: $data');
        print('✅ Number of faculties: ${data.length}');
        _logResponse('GET', endpoint, response.statusCode, 'Loaded ${data.length} faculties');
        
        return data.map<Map<String, dynamic>>((faculty) => {
          'id': faculty['id'].toString(),
          'name': faculty['name'],
          'code': faculty['code'] ?? '',
        }).toList();
      } else {
          print('❌ Error: Failed to load faculties');
        _logResponse('GET', endpoint, response.statusCode, 'Failed to load faculties');
        return [];
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception: $e');
        print('Error fetching faculties: $e');
      }
      return [];
    }
  }

  // 5. Get departments by faculty
  static Future<List<Map<String, dynamic>>> getDepartments(String facultyId) async {
    final endpoint = '/api/auth/departments-list/?faculty_id=$facultyId'; // FIXED: Added /api/auth/
    _logRequest('GET', endpoint, null);
    
    try {
      final response = await http.get(
        Uri.parse('$baseUrl$endpoint'),
        headers: getHeaders(),
      ).timeout(timeoutDuration);
      
      print('📡 Departments Response Status: ${response.statusCode}');
      print('📡 Departments Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        _logResponse('GET', endpoint, response.statusCode, 'Loaded ${data.length} departments');
        
        return data.map<Map<String, dynamic>>((dept) => {
          'id': dept['id'].toString(),
          'name': dept['name'],
          'code': dept['code'] ?? '',
          'faculty_id': dept['faculty_id']?.toString() ?? facultyId,
        }).toList();
      } else {
        _logResponse('GET', endpoint, response.statusCode, 'Failed to load departments');
        return [];
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching departments: $e');
      }
      return [];
    }
  }

  // 6. Check registration status
  static Future<Map<String, dynamic>> checkRegistrationStatus(String matricule) async {
    // Since we don't have a direct endpoint, we can try to login or check server
    return await loginStudent(matricule, 'dummy'); // Will fail with specific error
  }

  // 7. Test server connection
  static Future<Map<String, dynamic>> testConnection() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/auth/faculties-list/'),
        headers: getHeaders(),
      ).timeout(const Duration(seconds: 5));
      
      return {
        'success': response.statusCode == 200,
        'status': response.statusCode,
        'message': response.statusCode == 200 ? 'Server is running' : 'Server error',
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
        'message': 'Cannot connect to server. Please check: \n1. Server is running on port 8080\n2. Correct IP address\n3. Network connection',
      };
    }
  }

  // 8. Get server info
  static Future<Map<String, dynamic>> getServerInfo() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/auth/faculties-list/'),
        headers: getHeaders(),
      ).timeout(const Duration(seconds: 5));
      
      return {
        'success': response.statusCode == 200,
        'status': response.statusCode,
        'url': baseUrl,
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
        'url': baseUrl,
      };
    }
  }

  // 9. Unified login for all users
  static Future<Map<String, dynamic>> unifiedLogin(String identifier, String password) async {
    final endpoint = '/api/auth/unified-login/'; // FIXED: Added /api/auth/
    final data = {
      'identifier': identifier,
      'password': password,
    };
    
    _logRequest('POST', endpoint, {'identifier': identifier, 'password': '***'});
    
    try {
      final response = await http.post(
        Uri.parse('$baseUrl$endpoint'),
        headers: getHeaders(),
        body: jsonEncode(data),
      ).timeout(timeoutDuration);
      
      final responseBody = response.body.isNotEmpty ? jsonDecode(response.body) : {};
      _logResponse('POST', endpoint, response.statusCode, {
        'token': responseBody.containsKey('token') ? '***' : 'No token',
        'role': responseBody['user']?['role'],
      });
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': responseBody,
          'message': 'Login successful',
          'token': responseBody['token'],
          'user': responseBody['user'],
        };
      } else if (response.statusCode == 400 || response.statusCode == 401) {
        String errorMessage = 'Invalid credentials';
        if (responseBody.containsKey('error')) {
          errorMessage = responseBody['error'];
        }
        
        return {
          'success': false,
          'data': responseBody,
          'message': errorMessage,
        };
      } else if (response.statusCode == 403) {
        return {
          'success': false,
          'data': responseBody,
          'message': responseBody['message'] ?? 'Account is not active',
          'status': responseBody['status'] ?? 'PENDING',
        };
      } else {
        return {
          'success': false,
          'data': responseBody,
          'message': 'Login failed: ${response.statusCode}',
        };
      }
    } on SocketException {
      return {
        'success': false,
        'data': null,
        'message': 'No internet connection',
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Could not connect to server: $e',
      };
    } on FormatException {
      return {
        'success': false,
        'data': null,
        'message': 'Invalid server response',
      };
    } catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Unexpected error: ${e.toString()}',
      };
    }
  }
}

// Helper extension for string formatting
extension StringExtension on String {
  String toTitleCase() {
    if (isEmpty) return this;
    return split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }
}
