// lib/services/auth_service.dart - UPDATED WITH FLUTTER SECURE STORAGE
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService with ChangeNotifier {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/auth';
  
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  Map<String, dynamic>? _currentUser;
  Map<String, dynamic>? get currentUser => _currentUser;

  // ✅ UNIFIED LOGIN FOR ALL USERS
  Future<Map<String, dynamic>?> unifiedLogin(
      String identifier, String password) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      print('🔐 Unified login for: $identifier');

      final response = await http.post(
        Uri.parse('$_baseUrl/unified-login/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'identifier': identifier,
          'password': password,
        }),
      );

      print('Login status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data['token'] != null && data['user'] != null) {
          // Save token and user data using secure storage
          await _saveUserDataSecure(data);

          // Load current user data
          await loadCurrentUser();

          _isLoading = false;
          notifyListeners();
          return data;
        } else {
          _error = data['error'] ?? 'Login failed';
          _isLoading = false;
          notifyListeners();
          return null;
        }
      } else {
        final errorData = json.decode(response.body);
        _error = errorData['error'] ?? 'Login failed';
        print('❌ Login failed: ${response.body}');

        _isLoading = false;
        notifyListeners();
        return null;
      }
    } catch (e) {
      _error = 'Connection error: $e';
      print('❌ Login error: $e');

      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  // ✅ SAVE USER DATA USING SECURE STORAGE
  Future<void> _saveUserDataSecure(Map<String, dynamic> data) async {
    final token = data['token'];
    final user = data['user'];

    // Always save as 'matric' - for messaging system compatibility
    final String matric = user['matric'] ?? '';

    // Save all data to secure storage
    await _storage.write(key: 'auth_token', value: token);
    await _storage.write(key: 'user_id', value: user['id'].toString());
    await _storage.write(key: 'matric', value: matric);
    await _storage.write(key: 'email', value: user['email'] ?? '');
    await _storage.write(key: 'first_name', value: user['first_name'] ?? '');
    await _storage.write(key: 'last_name', value: user['last_name'] ?? '');
    await _storage.write(key: 'role', value: user['role'] ?? '');
    await _storage.write(key: 'username', value: user['username'] ?? '');

    // Save original fields for reference
    if (user['role'] == 'student') {
      await _storage.write(key: 'original_matric', value: user['original_matric'] ?? '');
    } else if (user['role'] == 'teacher') {
      await _storage.write(key: 'staff_id', value: user['staff_id'] ?? '');
    } else if (user['role'] == 'dean') {
      await _storage.write(key: 'dean_id', value: user['dean_id'] ?? '');
    }

    print('✅ User data saved to secure storage');
    print('Role: ${user['role']}');
    print('Matric (for messaging): $matric');
    print('Name: ${user['first_name']} ${user['last_name']}');

    if (user['role'] == 'teacher') {
      print('Staff ID: ${user['staff_id']}');
    } else if (user['role'] == 'dean') {
      print('Dean ID: ${user['dean_id']}');
    }
  }

  // ✅ GET MATRIC FOR MESSAGING
  Future<String?> getMatricForMessaging() async {
    return await _storage.read(key: 'matric');
  }

  // ✅ GET USER IDENTIFIER BASED ON ROLE
  Future<String?> getUserIdentifier() async {
    final role = await _storage.read(key: 'role');

    if (role == 'student') {
      final originalMatric = await _storage.read(key: 'original_matric');
      final matric = await _storage.read(key: 'matric');
      return originalMatric ?? matric;
    } else if (role == 'teacher') {
      final staffId = await _storage.read(key: 'staff_id');
      final matric = await _storage.read(key: 'matric');
      return staffId ?? matric;
    } else if (role == 'dean') {
      final deanId = await _storage.read(key: 'dean_id');
      final matric = await _storage.read(key: 'matric');
      return deanId ?? matric;
    } else {
      return await _storage.read(key: 'username');
    }
  }

  // ✅ LOAD CURRENT USER FROM SECURE STORAGE
  Future<void> loadCurrentUser() async {
    if (!await isLoggedIn()) {
      _currentUser = null;
      return;
    }

    _currentUser = {
      'id': await _storage.read(key: 'user_id'),
      'matric': await _storage.read(key: 'matric'),
      'email': await _storage.read(key: 'email'),
      'first_name': await _storage.read(key: 'first_name'),
      'last_name': await _storage.read(key: 'last_name'),
      'role': await _storage.read(key: 'role'),
      'username': await _storage.read(key: 'username'),
    };

    notifyListeners();
  }

  // ✅ CHECK IF LOGGED IN
  Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: 'auth_token');
    final userId = await _storage.read(key: 'user_id');

    return token != null && token.isNotEmpty && userId != null && userId.isNotEmpty;
  }

  // ✅ GET CURRENT USER DATA
  Future<Map<String, dynamic>?> getCurrentUser() async {
    if (_currentUser != null) {
      return _currentUser;
    }

    await loadCurrentUser();
    return _currentUser;
  }

  // ✅ LOGOUT - CLEAR SECURE STORAGE
  Future<void> logout() async {
    await _storage.deleteAll();

    _currentUser = null;
    _error = null;
    _isLoading = false;

    print('✅ Logged out - Secure storage cleared');
    notifyListeners();
  }

  // ✅ CLEAR ERROR
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // ✅ GET AUTH HEADERS
  Future<Map<String, String>> getAuthHeaders() async {
    final token = await _storage.read(key: 'auth_token');

    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  // ✅ GET MULTIPART HEADERS
  Future<Map<String, String>> getMultipartHeaders() async {
    final token = await _storage.read(key: 'auth_token');

    return {
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  // ✅ GET USER ID
  Future<String?> getUserId() async {
    return await _storage.read(key: 'user_id');
  }

  // ✅ GET TEACHER ID
  Future<String?> getTeacherId() async {
    final role = await _storage.read(key: 'role');

    if (role == 'teacher') {
      final staffId = await _storage.read(key: 'staff_id');
      final matric = await _storage.read(key: 'matric');
      return staffId ?? matric;
    }
    return await _storage.read(key: 'matric');
  }

  // ✅ GET AUTH TOKEN
  Future<String?> getToken() async {
    return await _storage.read(key: 'auth_token');
  }

  // ✅ GET ROLE
  Future<String?> getRole() async {
    return await _storage.read(key: 'role');
  }

  // ✅ INITIALIZE ON APP START
  Future<void> initialize() async {
    print('🔐 Initializing auth service...');
    if (await isLoggedIn()) {
      print('✅ User is logged in, loading user data...');
      await loadCurrentUser();
    } else {
      print('ℹ️ No user logged in');
    }
  }

  // ✅ GET COMPLETE USER DATA
  Future<Map<String, dynamic>> getCompleteCurrentUser() async {
    try {
      final role = await _storage.read(key: 'role') ?? 'student';

      return {
        'id': await _storage.read(key: 'user_id') ?? '0',
        'username': await _storage.read(key: 'username') ?? 'user',
        'matric': await _storage.read(key: 'matric') ?? '',
        'email': await _storage.read(key: 'email') ?? '',
        'first_name': await _storage.read(key: 'first_name') ?? 'User',
        'last_name': await _storage.read(key: 'last_name') ?? '',
        'role': role,
        'profile_picture': '',
        'identifier': await getUserIdentifier(),
      };
    } catch (e) {
      print('❌ Error getting complete current user: $e');
      return {
        'id': '0',
        'username': 'user',
        'first_name': 'User',
        'last_name': '',
        'profile_picture': '',
        'matric': '',
        'role': 'student',
      };
    }
  }
}