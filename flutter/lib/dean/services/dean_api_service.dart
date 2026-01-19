// lib/dean/services/dean_api_service.dart - COMPLETELY FIXED (No changes to AuthService)
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/services/auth_service.dart';

class DeanApiService {
  static const String baseUrl = '${BaseUrl.baseUrl}/api/dean/';
  
  // Create AuthService instance
  final AuthService _authService = AuthService();

  // ========== AUTH HELPER METHODS ==========
  
  Future<Map<String, String>> getAuthHeaders() async {
    try {
      final token = await _authService.getToken();
      
      if (token == null || token.isEmpty) {
        throw Exception('No authentication token found. Please login.');
      }
      
      return {
        'Content-Type': 'application/json',
        'Authorization': 'Token $token',
      };
    } catch (e) {
      print('❌ Error getting auth headers: $e');
      throw Exception('Authentication required. Please login again.');
    }
  }

  // ========== TEACHERS ENDPOINTS ==========

  Future<Map<String, dynamic>> getCurrentDeanTeachers({
    String? search,
    String? gender,
  }) async {
    try {
      print('👨‍🏫 Getting teachers for current dean...');
      
      // First get the dean ID
      final deanId = await getCurrentDeanId();
      if (deanId == null) {
        throw Exception('No dean ID found in storage. Please login as a dean.');
      }
      
      print('🔍 Dean ID: $deanId');
      
      // Build query parameters
      final Map<String, String> queryParams = {};
      queryParams['dean_id'] = deanId; // Add dean_id parameter
      
      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      if (gender != null && gender.isNotEmpty) queryParams['gender'] = gender;
      
      // Use the existing pattern: /api/dean/teachers/by-dean/?dean_id=DE-1111
      final uri = Uri.parse('${baseUrl}teachers/by-dean/')
          .replace(queryParameters: queryParams);
      
      print('📡 Request URL: ${uri.toString()}');
      
      // Use the same pattern as your other working endpoints (no auth headers)
      final response = await http.get(uri);

      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Teachers data received: ${data['total'] ?? data['teachers']?.length ?? 0} teachers');
        return data;
      } else {
        // Try to parse error message
        try {
          final errorData = json.decode(response.body);
          throw Exception(errorData['error'] ?? 'Failed to load teachers. Status: ${response.statusCode}');
        } catch (_) {
          throw Exception('Failed to load teachers. Status: ${response.statusCode} - ${response.body}');
        }
      }
    } catch (e) {
      print('❌ Error getting current dean teachers: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getTeachersSimple(String deanId, {String? search}) async {
    try {
      print('👨‍🏫 Getting teachers using simple method...');
      
      // First get the dean to get faculty ID
      final deanProfile = await getDeanProfile(deanId);
      final facultyId = deanProfile['faculty_id'];
      
      if (facultyId == null) {
        throw Exception('No faculty ID found for dean');
      }
      
      // Use the existing getTeachersByFaculty method
      return await getTeachersByFaculty(facultyId, search: search);
      
    } catch (e) {
      print('❌ Error in getTeachersSimple: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getCurrentDeanCourses({
    String? search,
    String? level,
    int? departmentId,
  }) async {
    try {
      print('📚 Getting courses for current dean...');
      
      // Get dean ID
      final deanId = await getCurrentDeanId();
      if (deanId == null) {
        throw Exception('No dean ID found. Please login as a dean.');
      }
      
      print('🔍 Dean ID: $deanId');
      
      // Build query parameters
      final Map<String, String> queryParams = {'dean_id': deanId};
      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      if (level != null && level.isNotEmpty) queryParams['level'] = level;
      if (departmentId != null) queryParams['department_id'] = departmentId.toString();
      
      final uri = Uri.parse('${baseUrl}courses/by-dean/')
          .replace(queryParameters: queryParams);
      
      print('📡 Request URL: ${uri.toString()}');
      
      final response = await http.get(uri);
      
      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['success'] == true) {
          print('✅ Courses data received: ${data['total'] ?? data['courses']?.length ?? 0} courses');
          return data;
        } else {
          throw Exception(data['error'] ?? 'Failed to load courses');
        }
      } else {
        // Try to parse error message
        try {
          final errorData = json.decode(response.body);
          throw Exception(errorData['error'] ?? 'Failed to load courses. Status: ${response.statusCode}');
        } catch (_) {
          throw Exception('Failed to load courses. Status: ${response.statusCode}');
        }
      }
    } catch (e) {
      print('❌ Error getting current dean courses: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getCourseFormData() async {
    try {
      print('📋 Getting course form data...');
      
      // Get faculty ID
      final faculty = await getCurrentDeanFaculty();
      final facultyId = faculty['id'];
      
      if (facultyId == null) {
        throw Exception('Faculty ID not found');
      }
      
      final uri = Uri.parse('${baseUrl}courses/form-data/')
          .replace(queryParameters: {'faculty_id': facultyId.toString()});
      
      print('📡 Request URL: ${uri.toString()}');
      
      final response = await http.get(uri);
      
      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['success'] == true) {
          print('✅ Form data loaded: ${data['teachers']?.length ?? 0} teachers, ${data['departments']?.length ?? 0} departments');
          return data;
        } else {
          throw Exception(data['error'] ?? 'Failed to load form data');
        }
      } else {
        throw Exception('Failed to load form data. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error getting course form data: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> createCourse({
    required String code,
    required String name,
    required String teacherId,
    required String departmentId,
    required String hours,
    required int credits,
    required String level,
  }) async {
    try {
      print('📝 Creating new course: $code');
      
      // Get faculty ID
      final faculty = await getCurrentDeanFaculty();
      final facultyId = faculty['id'];
      
      if (facultyId == null) {
        throw Exception('Faculty ID not found');
      }
      
      // Prepare course data
      final courseData = {
        'code': code.toUpperCase(),
        'name': name,
        'teacher_id': teacherId,
        'department_id': departmentId,
        'faculty_id': facultyId,
        'hours': hours,
        'credits': credits,
        'level': level,
      };
      
      print('📦 Course data: $courseData');
      
      final response = await http.post(
        Uri.parse('${baseUrl}courses/create/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(courseData),
      );
      
      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        
        if (data['success'] == true) {
          print('✅ Course created successfully: ${data['course']?['code']}');
          return data;
        } else {
          throw Exception(data['error'] ?? 'Failed to create course');
        }
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Failed to create course. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error creating course: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getTeacherDetails(String teacherId) async {
    try {
      print('👤 Getting details for teacher: $teacherId');
      
      final headers = await getAuthHeaders();
      final url = '${baseUrl}teacher/$teacherId/details/';
      
      print('📡 Request URL: $url');
      
      final response = await http.get(Uri.parse(url), headers: headers);
      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Teacher details received');
        return data;
      } else {
        throw Exception('Failed to load teacher details. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error getting teacher details: $e');
      rethrow;
    }
  }

  // ========== DEBUG METHODS ==========

  Future<void> debugPrintAuthInfo() async {
    try {
      final token = await _authService.getToken();
      final role = await _authService.getRole();
      final matric = await _authService.getMatricForMessaging();
      final user = await _authService.getCompleteCurrentUser();
      
      print('🔍 DEBUG - Auth Information:');
      print('  Token: ${token?.substring(0, 20)}...');
      print('  Role: $role');
      print('  Matric: $matric');
      print('  Full User Data: $user');
    } catch (e) {
      print('❌ Error printing debug info: $e');
    }
  }

  // ========== CORE METHODS ==========
  
  // Helper to get dean ID from storage - FIXED VERSION
  Future<String?> getCurrentDeanId() async {
    try {
      final role = await _authService.getRole();
      
      if (role == 'dean') {
        // For deans, the matric field contains the dean ID
        final matric = await _authService.getMatricForMessaging();
        
        if (matric != null && matric.isNotEmpty) {
          print('🔍 Current dean ID from matric: $matric');
          return matric;
        }
        
        // Try getUserIdentifier as fallback
        final identifier = await _authService.getUserIdentifier();
        if (identifier != null && identifier.isNotEmpty) {
          print('🔍 Current dean ID from identifier: $identifier');
          return identifier;
        }
        
        // Get complete user data
        final user = await _authService.getCompleteCurrentUser();
        final userMatric = user['matric'];
        if (userMatric != null && userMatric.toString().isNotEmpty) {
          print('🔍 Current dean ID from complete user: $userMatric');
          return userMatric.toString();
        }
      }
      
      print('⚠️ User is not a dean or dean ID not found. Role: $role');
      return null;
    } catch (e) {
      print('❌ Error getting dean ID: $e');
      return null;
    }
  }

  // Check if current user is a dean
  Future<bool> isCurrentUserDean() async {
    try {
      final role = await _authService.getRole();
      return role == 'dean';
    } catch (e) {
      print('❌ Error checking user role: $e');
      return false;
    }
  }

  // ========== SIMPLE PUBLIC ENDPOINTS ==========

  // 1. GET DEAN PROFILE BY ID
  Future<Map<String, dynamic>> getDeanProfile(String deanId) async {
    try {
      final url = '${baseUrl}dean/$deanId/';
      print('📞 Getting dean profile from: $url');
      
      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      );

      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Dean profile received');
        return data;
      } else {
        throw Exception('Failed to load dean profile. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error getting dean profile: $e');
      rethrow;
    }
  }

  // 2. GET DASHBOARD BY DEAN ID
  Future<Map<String, dynamic>> getDashboardStats(String deanId) async {
    try {
      final url = '${baseUrl}dean/$deanId/dashboard/';
      print('📊 Getting dashboard from: $url');
      
      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      );

      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Dashboard data received');
        return data;
      } else {
        throw Exception('Failed to load dashboard. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error getting dashboard: $e');
      rethrow;
    }
  }

  // 3. GET STUDENTS BY FACULTY
  Future<Map<String, dynamic>> getStudentsByFaculty(int facultyId, {String? search, int? departmentId, String? level}) async {
    try {
      print('🎓 Getting students for faculty: $facultyId');
      
      // Build query parameters
      final Map<String, String> queryParams = {};
      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      if (departmentId != null) queryParams['department_id'] = departmentId.toString();
      if (level != null && level.isNotEmpty) queryParams['level'] = level;
      
      final uri = Uri.parse('${baseUrl}faculty/$facultyId/students/')
          .replace(queryParameters: queryParams);
      
      print('📡 Request URL: ${uri.toString()}');
      
      final response = await http.get(uri);

      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Students data received: ${data['students']?.length ?? 0} students');
        return data;
      } else {
        print('❌ Response body: ${response.body}');
        throw Exception('Failed to load students. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error getting students: $e');
      rethrow;
    }
  }

  // 4. GET TEACHERS BY FACULTY
  Future<Map<String, dynamic>> getTeachersByFaculty(int facultyId, {String? search}) async {
    try {
      print('👨‍🏫 Getting teachers for faculty: $facultyId');
      
      final Map<String, String> queryParams = {};
      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      
      final uri = Uri.parse('${baseUrl}faculty/$facultyId/teachers/')
          .replace(queryParameters: queryParams);
      
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Teachers data received: ${data['teachers']?.length ?? 0} teachers');
        return data;
      } else {
        throw Exception('Failed to load teachers. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error getting teachers: $e');
      rethrow;
    }
  }

  // 5. GET ANNOUNCEMENTS BY FACULTY
  Future<Map<String, dynamic>> getAnnouncementsByFaculty(int facultyId) async {
    try {
      final response = await http.get(
        Uri.parse('${baseUrl}faculty/$facultyId/announcements/'),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load announcements. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error getting announcements: $e');
      rethrow;
    }
  }

  // 6. GET DEPARTMENTS BY FACULTY
  Future<Map<String, dynamic>> getDepartmentsByFaculty(int facultyId) async {
    try {
      final response = await http.get(
        Uri.parse('${baseUrl}faculty/$facultyId/departments/'),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load departments. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error getting departments: $e');
      rethrow;
    }
  }

  // 7. GET STUDENT BY MATRICULE
  Future<Map<String, dynamic>> getStudentByMatricule(String matricule) async {
    try {
      final response = await http.get(
        Uri.parse('${baseUrl}student/$matricule/'),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load student. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error getting student: $e');
      rethrow;
    }
  }

  // 8. GET TEACHER BY ID
  Future<Map<String, dynamic>> getTeacherById(String teacherId) async {
    try {
      final response = await http.get(
        Uri.parse('${baseUrl}teacher/$teacherId/'),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load teacher. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error getting teacher: $e');
      rethrow;
    }
  }

  // 9. GET ALL DEANS (debugging)
  Future<Map<String, dynamic>> getAllDeans() async {
    try {
      final url = '${baseUrl}deans/all/';
      print('📋 Getting all deans from: $url');
      
      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load deans. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error getting all deans: $e');
      rethrow;
    }
  }

  // ========== CONVENIENCE METHODS (for current dean) ==========

  // 10. GET CURRENT DEAN PROFILE
  Future<Map<String, dynamic>> getCurrentDeanProfile() async {
    try {
      final deanId = await getCurrentDeanId();
      if (deanId == null) {
        throw Exception('No dean ID found in storage. Please login as a dean.');
      }
      return await getDeanProfile(deanId);
    } catch (e) {
      print('❌ Error getting current dean profile: $e');
      rethrow;
    }
  }

  // 11. GET CURRENT DEAN DASHBOARD
  Future<Map<String, dynamic>> getCurrentDeanDashboard() async {
    try {
      final deanId = await getCurrentDeanId();
      if (deanId == null) {
        throw Exception('No dean ID found in storage. Please login as a dean.');
      }
      return await getDashboardStats(deanId);
    } catch (e) {
      print('❌ Error getting current dean dashboard: $e');
      rethrow;
    }
  }

  // 12. GET FACULTY FOR CURRENT DEAN
  Future<Map<String, dynamic>> getCurrentDeanFaculty() async {
    try {
      final profile = await getCurrentDeanProfile();
      
      print('🔍 Checking faculty in profile...');
      
      // Try different ways to get faculty
      Map<String, dynamic>? faculty;
      
      if (profile['faculty'] != null) {
        // Case 1: faculty is a map
        if (profile['faculty'] is Map) {
          faculty = Map<String, dynamic>.from(profile['faculty']);
        }
        // Case 2: faculty is a string representation
        else if (profile['faculty'] is String && profile['faculty'].isNotEmpty) {
          faculty = {'name': profile['faculty']};
        }
      }
      
      // Case 3: Check for faculty_id and faculty_name separately
      if (faculty == null || faculty.isEmpty) {
        faculty = {};
        if (profile['faculty_id'] != null) {
          faculty['id'] = profile['faculty_id'];
        }
        if (profile['faculty_name'] != null) {
          faculty['name'] = profile['faculty_name'];
        }
        if (profile['faculty_code'] != null) {
          faculty['code'] = profile['faculty_code'];
        }
      }
      
      // Case 4: If still no faculty, try to get it from dean's faculty field
      if ((faculty == null || faculty.isEmpty || faculty['id'] == null) && profile['dean'] != null) {
        final deanData = profile['dean'];
        if (deanData is Map && deanData['faculty'] != null) {
          faculty = Map<String, dynamic>.from(deanData['faculty']);
        }
      }
      
      if (faculty == null || faculty.isEmpty || faculty['id'] == null) {
        print('❌ No faculty found in profile. Available profile data:');
        profile.forEach((key, value) {
          print('  $key: $value');
        });
        throw Exception('No faculty found for current dean');
      }
      
      print('✅ Faculty found: ${faculty['name']} (ID: ${faculty['id']})');
      
      return {
        'id': faculty['id'] ?? 0,
        'name': faculty['name'] ?? 'Faculty',
        'code': faculty['code'] ?? '',
      };
    } catch (e) {
      print('❌ Error getting faculty: $e');
      rethrow;
    }
  }

  // 13. GET STUDENTS FOR CURRENT DEAN'S FACULTY
  Future<Map<String, dynamic>> getStudentsForCurrentFaculty({
    String? search,
    int? departmentId,
    String? level,
  }) async {
    try {
      print('🎓 Getting students for current dean\'s faculty...');
      
      // First get faculty ID
      final faculty = await getCurrentDeanFaculty();
      final facultyId = faculty['id'];
      
      if (facultyId == null) {
        throw Exception('Faculty ID not found');
      }
      
      print('🔍 Faculty ID: $facultyId, Name: ${faculty['name']}');
      
      // Now get students for this faculty
      return await getStudentsByFaculty(
        facultyId,
        search: search,
        departmentId: departmentId,
        level: level,
      );
    } catch (e) {
      print('❌ Error getting students for current faculty: $e');
      rethrow;
    }
  }

  // Get teachers for current faculty
  Future<Map<String, dynamic>> getTeachersForCurrentFaculty({String? search}) async {
    try {
      print('👨‍🏫 Getting teachers for current dean\'s faculty...');
      
      // First get faculty ID
      final faculty = await getCurrentDeanFaculty();
      final facultyId = faculty['id'];
      
      if (facultyId == null) {
        throw Exception('Faculty ID not found');
      }
      
      print('🔍 Faculty ID: $facultyId, Name: ${faculty['name']}');
      
      // Now get teachers for this faculty
      return await getTeachersByFaculty(facultyId, search: search);
    } catch (e) {
      print('❌ Error getting teachers for current faculty: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> updateCurrentDeanProfile({
    required String firstName,
    required String lastName,
    required String email,
    String? phone,
  }) async {
    try {
      final deanId = await getCurrentDeanId();
      if (deanId == null) {
        throw Exception('No dean ID found in storage');
      }
      
      return await updateDeanProfile(
        deanId: deanId,
        firstName: firstName,
        lastName: lastName,
        email: email,
        phone: phone,
      );
    } catch (e) {
      print('❌ Error updating current dean profile: $e');
      rethrow;
    }
  }

  // CHANGE CURRENT DEAN PASSWORD
  Future<Map<String, dynamic>> changeCurrentDeanPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final deanId = await getCurrentDeanId();
      if (deanId == null) {
        throw Exception('No dean ID found in storage');
      }
      
      return await changeDeanPassword(
        deanId: deanId,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
    } catch (e) {
      print('❌ Error changing current dean password: $e');
      rethrow;
    }
  }

  // 15. GET ANNOUNCEMENTS FOR CURRENT DEAN'S FACULTY
  Future<Map<String, dynamic>> getAnnouncementsForCurrentFaculty() async {
    try {
      print('📢 Getting announcements for current dean...');
      
      // Get dean ID
      final deanId = await getCurrentDeanId();
      if (deanId == null) {
        throw Exception('No dean ID found. Please login as a dean.');
      }
      
      final uri = Uri.parse('${baseUrl}announcements/')
          .replace(queryParameters: {'dean_id': deanId});
      
      print('📡 Request URL: ${uri.toString()}');
      
      final response = await http.get(uri);
      
      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['success'] == true) {
          print('✅ Announcements data received: ${data['total'] ?? data['announcements']?.length ?? 0} announcements');
          return data;
        } else {
          throw Exception(data['error'] ?? 'Failed to load announcements');
        }
      } else {
        throw Exception('Failed to load announcements. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error getting announcements: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> updateDeanProfile({
    required String deanId,
    required String firstName,
    required String lastName,
    required String email,
    String? phone,
  }) async {
    try {
      final url = '${baseUrl}dean/$deanId/update/';
      print('📝 Updating dean profile at: $url');
      
      final response = await http.put(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'first_name': firstName,
          'last_name': lastName,
          'email': email,
          if (phone != null && phone.isNotEmpty) 'phone': phone,
        }),
      );

      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Dean profile updated successfully');
        return data;
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Failed to update profile. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error updating dean profile: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> changeDeanPassword({
    required String deanId,
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final url = '${baseUrl}dean/$deanId/change-password/';
      print('🔐 Changing password at: $url');
      
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'current_password': currentPassword,
          'new_password': newPassword,
        }),
      );

      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Password changed successfully');
        return data;
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Failed to change password. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error changing password: $e');
      rethrow;
    }
  }

  // 16. GET DEPARTMENTS FOR CURRENT DEAN'S FACULTY
  Future<Map<String, dynamic>> getDepartmentsForCurrentFaculty() async {
    try {
      print('🏢 Getting departments for current dean\'s faculty...');
      
      // First get faculty ID
      final faculty = await getCurrentDeanFaculty();
      final facultyId = faculty['id'];
      
      if (facultyId == null) {
        throw Exception('Faculty ID not found');
      }
      
      return await getDepartmentsByFaculty(facultyId);
    } catch (e) {
      print('❌ Error getting departments for current faculty: $e');
      rethrow;
    }
  }

  // ========== VALIDATION & UTILITY METHODS ==========

  // VALIDATE USER IS DEAN
  Future<Map<String, dynamic>> validateDeanUser() async {
    try {
      final isDean = await isCurrentUserDean();
      if (!isDean) {
        return {
          'is_valid': false,
          'error': 'Current user is not a dean. Please login as a dean.'
        };
      }
      
      final deanId = await getCurrentDeanId();
      if (deanId == null) {
        return {
          'is_valid': false,
          'error': 'Dean ID not found in storage. Please login again.'
        };
      }
      
      return {
        'is_valid': true,
        'dean_id': deanId,
        'message': 'User is a valid dean'
      };
      
    } catch (e) {
      print('❌ Error validating dean user: $e');
      return {
        'is_valid': false,
        'error': e.toString()
      };
    }
  }
  
  // GET CURRENT USER INFO
  Future<Map<String, dynamic>> getCurrentUserInfo() async {
    try {
      final user = await _authService.getCompleteCurrentUser();
      
      return {
        'id': user['id'],
        'username': user['username'],
        'email': user['email'],
        'first_name': user['first_name'],
        'last_name': user['last_name'],
        'role': user['role'],
        'matric': user['matric'],
        'identifier': user['identifier'],
      };
    } catch (e) {
      print('❌ Error getting user info: $e');
      return {};
    }
  }

  // DEBUG: PRINT ALL SAVED DATA
  Future<void> debugSavedData() async {
    try {
      final user = await _authService.getCompleteCurrentUser();
      
      print('🔍 DEBUG - All Saved Data:');
      print('  Token: ${(await _authService.getToken())?.substring(0, 20)}...');
      print('  User ID: ${user['id']}');
      print('  Role: ${user['role']}');
      print('  Matric: ${user['matric']}');
      print('  First Name: ${user['first_name']}');
      print('  Last Name: ${user['last_name']}');
      print('  Email: ${user['email']}');
    } catch (e) {
      print('❌ Error debugging saved data: $e');
    }
  }
}