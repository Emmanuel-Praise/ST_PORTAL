// api_service.dart - CORRECTED VERSION
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/registrar/models/student.dart';
import 'package:catuc/registrar/models/teacher.dart';
import 'package:catuc/registrar/models/dean.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // FOR WINDOWS DESKTOP
  static const String baseUrl = '${BaseUrl.baseUrl}/api/';
  
  // Helper function to get auth token
  static Future<String?> _getAuthToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('auth_token');
    } catch (e) {
      print('Error getting auth token: $e');
      return null;
    }
  }
  
  // Helper function to get headers with auth token
  static Future<Map<String, String>> _getHeaders() async {
    final token = await _getAuthToken();
    Map<String, String> headers = {
      'Content-Type': 'application/json',
    };
    
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Token $token';
    }
    
    return headers;
  }
  
  // ========== STUDENT FUNCTIONS ==========

  static Future<List<Student>> getStudents() async {
    try {
      print('📡 Requesting students from: ${baseUrl}registrar/students/');
      final headers = await _getHeaders();
      
      final response = await http.get(
        Uri.parse('${baseUrl}registrar/students/'),
        headers: headers,
      ).timeout(Duration(seconds: 10));
      
      print('✅ Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('📊 Data received: ${data.runtimeType}');
        
        if (data is List) {
          print('📦 Converting ${data.length} students to models');
          if (data.isEmpty) {
            print('⚠️ No students returned from API');
          }
          return data.map((json) => Student.fromJson(json)).toList();
        } else if (data is Map && data.containsKey('results')) {
          final results = data['results'] as List;
          print('📦 Converting ${results.length} students to models');
          if (results.isEmpty) {
            print('⚠️ No students in paginated results');
          }
          return results.map((json) => Student.fromJson(json)).toList();
        } else {
          print('⚠️ Unexpected response format: $data');
          return [];
        }
      } else {
        print('❌ Error ${response.statusCode}: ${response.body}');
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      print('💥 Exception in getStudents: $e');
      throw Exception('Network error: $e');
    }
  }

  static Future<Student> createStudent(Student student) async {
    try {
      print('📤 Creating student: ${student.fullName}');
      print('📤 Student data: ${student.toJson()}');
      
      final headers = await _getHeaders();
      
      final response = await http.post(
        Uri.parse('${baseUrl}registrar/students/'),
        headers: headers,
        body: json.encode(student.toJson()),
      );
      
      print('📡 Create response: ${response.statusCode}');
      print('📡 Response body: ${response.body}');
      
      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        print('✅ Student created successfully');
        return Student.fromJson(data);
      } else {
        print('❌ Create failed: ${response.body}');
        throw Exception('Failed to create student: ${response.body}');
      }
    } catch (e) {
      print('💥 Exception in createStudent: $e');
      throw Exception('Network error: $e');
    }
  }

  // Add this method to api_service.dart
  static Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      print('📡 Requesting dashboard stats from: ${baseUrl}accounts/dashboard-stats/');
      final headers = await _getHeaders();
      
      final response = await http.get(
        Uri.parse('${baseUrl}accounts/dashboard-stats/'),
        headers: headers,
      ).timeout(Duration(seconds: 10));
      
      print('📡 Dashboard stats response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Dashboard stats loaded successfully');
        return data['data'];
      } else {
        print('❌ Failed to load dashboard stats: ${response.statusCode}');
        print('Response body: ${response.body}');
        throw Exception('Failed to load dashboard stats: ${response.statusCode}');
      }
    } catch (e) {
      print('💥 Exception in getDashboardStats: $e');
      throw Exception('Network error: $e');
    }
  }
  
  static Future<Student> updateStudent(Student student) async {
    try {
      print('🔄 Updating student ID: ${student.id}');
      final headers = await _getHeaders();
      
      final response = await http.put(
        Uri.parse('${baseUrl}registrar/students/${student.id}/'),
        headers: headers,
        body: json.encode(student.toJson()),
      );
      
      print('📡 Update response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Student updated successfully');
        return Student.fromJson(data);
      } else {
        print('❌ Update failed: ${response.body}');
        throw Exception('Failed to update student: ${response.body}');
      }
    } catch (e) {
      print('💥 Exception in updateStudent: $e');
      throw Exception('Network error: $e');
    }
  }
  
  static Future<void> deleteStudent(int studentId) async {
    try {
      print('🗑️ Deleting student ID: $studentId');
      final headers = await _getHeaders();
      
      final response = await http.delete(
        Uri.parse('${baseUrl}registrar/students/$studentId/'),
        headers: headers,
      );
      
      print('📡 Delete response: ${response.statusCode}');
      
      if (response.statusCode != 204) {
        throw Exception('Failed to delete student');
      }
      print('✅ Student deleted successfully');
    } catch (e) {
      print('💥 Exception in deleteStudent: $e');
      throw Exception('Network error: $e');
    }
  }
  
  // ========== TEACHER FUNCTIONS ==========
  
  static Future<List<Teacher>> getTeachers() async {
    try {
      print('📡 Requesting teachers from: ${baseUrl}registrar/teachers/');
      final headers = await _getHeaders();
      
      final response = await http.get(
        Uri.parse('${baseUrl}registrar/teachers/'),
        headers: headers,
      );
      
      print('📡 Teachers response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data is List) {
          print('✅ Loaded ${data.length} teachers');
          return data.map((json) => Teacher.fromJson(json)).toList();
        } else if (data is Map && data.containsKey('results')) {
          final results = data['results'] as List;
          print('✅ Loaded ${results.length} teachers');
          return results.map((json) => Teacher.fromJson(json)).toList();
        }
        print('⚠️ Unexpected teachers response format');
        return [];
      } else {
        print('❌ Failed to load teachers: ${response.statusCode}');
        throw Exception('Failed to load teachers');
      }
    } catch (e) {
      print('💥 Exception in getTeachers: $e');
      throw Exception('Network error: $e');
    }
  }
  
  static Future<Teacher> createTeacher(Teacher teacher) async {
    try {
      print('📤 Creating teacher: ${teacher.fullName}');
      print('📤 Teacher data: ${teacher.toJson()}');
      final headers = await _getHeaders();
      
      final response = await http.post(
        Uri.parse('${baseUrl}registrar/teachers/'),
        headers: headers,
        body: json.encode(teacher.toJson()),
      );
      
      print('📡 Create teacher response: ${response.statusCode}');
      print('📡 Response body: ${response.body}');
      
      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        print('✅ Teacher created successfully');
        return Teacher.fromJson(data);
      } else {
        print('❌ Create teacher failed: ${response.body}');
        throw Exception('Failed to create teacher: ${response.body}');
      }
    } catch (e) {
      print('💥 Exception in createTeacher: $e');
      throw Exception('Network error: $e');
    }
  }
  
  // NEW: UPDATE TEACHER METHOD
  static Future<Teacher> updateTeacher(Teacher teacher) async {
    try {
      print('🔄 Updating teacher ID: ${teacher.id}');
      final headers = await _getHeaders();
      
      final response = await http.put(
        Uri.parse('${baseUrl}registrar/teachers/${teacher.id}/'),
        headers: headers,
        body: json.encode(teacher.toJson()),
      );
      
      print('📡 Update teacher response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Teacher updated successfully');
        return Teacher.fromJson(data);
      } else {
        print('❌ Update teacher failed: ${response.body}');
        throw Exception('Failed to update teacher: ${response.body}');
      }
    } catch (e) {
      print('💥 Exception in updateTeacher: $e');
      throw Exception('Network error: $e');
    }
  }
  
  // NEW: DELETE TEACHER METHOD (if needed)
  static Future<void> deleteTeacher(int teacherId) async {
    try {
      print('🗑️ Deleting teacher ID: $teacherId');
      final headers = await _getHeaders();
      
      final response = await http.delete(
        Uri.parse('${baseUrl}registrar/teachers/$teacherId/'),
        headers: headers,
      );
      
      print('📡 Delete teacher response: ${response.statusCode}');
      
      if (response.statusCode != 204) {
        throw Exception('Failed to delete teacher');
      }
      print('✅ Teacher deleted successfully');
    } catch (e) {
      print('💥 Exception in deleteTeacher: $e');
      throw Exception('Network error: $e');
    }
  }
  
  // ========== DEAN FUNCTIONS ==========
  
static Future<List<Dean>> getDeans() async {
  try {
    print('📡 Requesting deans from: ${baseUrl}registrar/deans/');
    final headers = await _getHeaders();
    
    final response = await http.get(
      Uri.parse('${baseUrl}registrar/deans/'),
      headers: headers,
    ).timeout(Duration(seconds: 10));
    
    print('📡 Deans response status: ${response.statusCode}');
    
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      print('✅ Deans API response type: ${data.runtimeType}');
      
      if (data is List) {
        print('✅ Loaded ${data.length} deans');
        return data.map((json) {
          try {
            return Dean.fromJson(json);
          } catch (e) {
            print('❌ Error parsing dean: $e');
            print('Problematic dean data: $json');
            // Return a placeholder dean WITH ALL REQUIRED FIELDS
            return Dean(
              id: 0,
              deanId: 'ERROR',
              fullName: 'Error Loading',
              email: '',
              phone: '',
              faculty: 'Error',
              facultyId: 0, // ADD THIS REQUIRED FIELD
            );
          }
        }).toList();
      } else if (data is Map && data.containsKey('results')) {
        final results = data['results'] as List;
        print('✅ Loaded ${results.length} deans from paginated results');
        return results.map((json) => Dean.fromJson(json)).toList();
      } else {
        print('⚠️ Unexpected deans response format: ${data.runtimeType}');
        print('Data: $data');
        return [];
      }
    } else {
      print('❌ Failed to load deans: ${response.statusCode}');
      print('Response body: ${response.body}');
      throw Exception('Failed to load deans: ${response.body}');
    }
  } catch (e) {
    print('💥 Exception in getDeans: $e');
    throw Exception('Network error: $e');
  }
}

// In api_service.dart - UPDATE createDean method with better logging
static Future<Dean> createDean(Dean dean) async {
  try {
    print('📤 Creating dean: ${dean.fullName}');
    print('📤 Dean data: ${dean.toJson()}');
    print('📤 Dean facultyId: ${dean.facultyId}');
    
    final headers = await _getHeaders();
    
    // Log headers for debugging
    print('🔑 Headers: $headers');
    
    final response = await http.post(
      Uri.parse('${baseUrl}registrar/deans/'),
      headers: headers,
      body: json.encode(dean.toJson()),
    );
    
    print('📡 Create dean response: ${response.statusCode}');
    print('📡 Response body: ${response.body}');
    
    if (response.statusCode == 201) {
      final data = json.decode(response.body);
      print('✅ Dean created successfully');
      return Dean.fromJson(data);
    } else {
      print('❌ Create dean failed: ${response.body}');
      throw Exception('Failed to create dean: ${response.body}');
    }
  } catch (e) {
    print('💥 Exception in createDean: $e');
    throw Exception('Network error: $e');
  }
}

  // NEW: UPDATE DEAN METHOD
  static Future<Dean> updateDean(Dean dean) async {
    try {
      print('🔄 Updating dean ID: ${dean.id}');
      final headers = await _getHeaders();
      
      final response = await http.put(
        Uri.parse('${baseUrl}registrar/deans/${dean.id}/'),
        headers: headers,
        body: json.encode(dean.toJson()),
      );
      
      print('📡 Update dean response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Dean updated successfully');
        return Dean.fromJson(data);
      } else {
        print('❌ Update dean failed: ${response.body}');
        throw Exception('Failed to update dean: ${response.body}');
      }
    } catch (e) {
      print('💥 Exception in updateDean: $e');
      throw Exception('Network error: $e');
    }
  }
  
  // NEW: DELETE DEAN METHOD (if needed)
  static Future<void> deleteDean(int deanId) async {
    try {
      print('🗑️ Deleting dean ID: $deanId');
      final headers = await _getHeaders();
      
      final response = await http.delete(
        Uri.parse('${baseUrl}registrar/deans/$deanId/'),
        headers: headers,
      );
      
      print('📡 Delete dean response: ${response.statusCode}');
      
      if (response.statusCode != 204) {
        throw Exception('Failed to delete dean');
      }
      print('✅ Dean deleted successfully');
    } catch (e) {
      print('💥 Exception in deleteDean: $e');
      throw Exception('Network error: $e');
    }
  }
  
  // ========== BULK LEVEL UPDATE ==========
  
  static Future<Map<String, dynamic>> bulkLevelUpdate({
    required List<int> studentIds,
    required String fromLevel,
    required String toLevel,
  }) async {
    try {
      print('🔄 Bulk updating levels: $fromLevel → $toLevel for $studentIds');
      final headers = await _getHeaders();
      
      final response = await http.post(
        Uri.parse('${baseUrl}registrar/students/bulk_level_update/'),
        headers: headers,
        body: json.encode({
          'student_ids': studentIds,
          'from_level': fromLevel,
          'to_level': toLevel,
        }),
      );
      
      print('📡 Bulk update response: ${response.statusCode}');
      print('📡 Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Bulk update successful: $data');
        return data;
      } else {
        print('❌ Bulk update failed: ${response.body}');
        throw Exception('Failed bulk update: ${response.body}');
      }
    } catch (e) {
      print('💥 Exception in bulkLevelUpdate: $e');
      throw Exception('Network error: $e');
    }
  }
  
  // ========== FACULTY & DEPARTMENT FUNCTIONS ==========
  
  static Future<List<Map<String, dynamic>>> getFaculties() async {
    try {
      print('📡 Requesting faculties from: ${baseUrl}core/faculties/');
      final headers = await _getHeaders();
      
      final response = await http.get(
        Uri.parse('${baseUrl}core/faculties/'),
        headers: headers,
      );
      
      print('📡 Faculties response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Faculties loaded successfully: ${data.length} items');
        
        // Handle both list and paginated responses
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        } else if (data is Map && data.containsKey('results')) {
          return List<Map<String, dynamic>>.from(data['results']);
        }
        return [];
      } else {
        print('❌ Failed to load faculties: ${response.statusCode}');
        print('Response body: ${response.body}');
        return [];
      }
    } catch (e) {
      print('💥 Exception in getFaculties: $e');
      return [];
    }
  }
  
  static Future<List<Map<String, dynamic>>> getDepartments() async {
    try {
      print('📡 Requesting departments from: ${baseUrl}core/departments/');
      final headers = await _getHeaders();
      
      final response = await http.get(
        Uri.parse('${baseUrl}core/departments/'),
        headers: headers,
      );
      
      print('📡 Departments response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Departments loaded successfully: ${data.length} items');
        
        // Handle both list and paginated responses
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        } else if (data is Map && data.containsKey('results')) {
          return List<Map<String, dynamic>>.from(data['results']);
        }
        return [];
      } else {
        print('❌ Failed to load departments: ${response.statusCode}');
        print('Response body: ${response.body}');
        return [];
      }
    } catch (e) {
      print('💥 Exception in getDepartments: $e');
      return [];
    }
  }
}