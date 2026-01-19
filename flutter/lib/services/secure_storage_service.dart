// lib/services/secure_storage_service.dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  // Keys
  static const String _authTokenKey = 'auth_token';
  static const String _userIdKey = 'user_id';
  static const String _matricKey = 'matric';
  static const String _emailKey = 'email';
  static const String _firstNameKey = 'first_name';
  static const String _lastNameKey = 'last_name';
  static const String _roleKey = 'role';
  static const String _usernameKey = 'username';
  static const String _originalMatricKey = 'original_matric';
  static const String _staffIdKey = 'staff_id';
  static const String _deanIdKey = 'dean_id';

  // Save methods
  static Future<void> saveAuthToken(String token) async {
    await _storage.write(key: _authTokenKey, value: token);
  }

  static Future<void> saveUserId(String userId) async {
    await _storage.write(key: _userIdKey, value: userId);
  }

  static Future<void> saveMatric(String matric) async {
    await _storage.write(key: _matricKey, value: matric);
  }

  static Future<void> saveEmail(String email) async {
    await _storage.write(key: _emailKey, value: email);
  }

  static Future<void> saveFirstName(String firstName) async {
    await _storage.write(key: _firstNameKey, value: firstName);
  }

  static Future<void> saveLastName(String lastName) async {
    await _storage.write(key: _lastNameKey, value: lastName);
  }

  static Future<void> saveRole(String role) async {
    await _storage.write(key: _roleKey, value: role);
  }

  static Future<void> saveUsername(String username) async {
    await _storage.write(key: _usernameKey, value: username);
  }

  static Future<void> saveOriginalMatric(String originalMatric) async {
    await _storage.write(key: _originalMatricKey, value: originalMatric);
  }

  static Future<void> saveStaffId(String staffId) async {
    await _storage.write(key: _staffIdKey, value: staffId);
  }

  static Future<void> saveDeanId(String deanId) async {
    await _storage.write(key: _deanIdKey, value: deanId);
  }

  // Read methods
  static Future<String?> getAuthToken() async {
    return await _storage.read(key: _authTokenKey);
  }

  static Future<String?> getUserId() async {
    return await _storage.read(key: _userIdKey);
  }

  static Future<String?> getMatric() async {
    return await _storage.read(key: _matricKey);
  }

  static Future<String?> getEmail() async {
    return await _storage.read(key: _emailKey);
  }

  static Future<String?> getFirstName() async {
    return await _storage.read(key: _firstNameKey);
  }

  static Future<String?> getLastName() async {
    return await _storage.read(key: _lastNameKey);
  }

  static Future<String?> getRole() async {
    return await _storage.read(key: _roleKey);
  }

  static Future<String?> getUsername() async {
    return await _storage.read(key: _usernameKey);
  }

  static Future<String?> getOriginalMatric() async {
    return await _storage.read(key: _originalMatricKey);
  }

  static Future<String?> getStaffId() async {
    return await _storage.read(key: _staffIdKey);
  }

  static Future<String?> getDeanId() async {
    return await _storage.read(key: _deanIdKey);
  }

  // Check if logged in
  static Future<bool> isLoggedIn() async {
    final token = await getAuthToken();
    final userId = await getUserId();
    return token != null && token.isNotEmpty && userId != null && userId.isNotEmpty;
  }

  // Clear all data (logout)
  static Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  // Get all user data as map
  static Future<Map<String, dynamic>> getAllUserData() async {
    return {
      'auth_token': await getAuthToken(),
      'user_id': await getUserId(),
      'matric': await getMatric(),
      'email': await getEmail(),
      'first_name': await getFirstName(),
      'last_name': await getLastName(),
      'role': await getRole(),
      'username': await getUsername(),
      'original_matric': await getOriginalMatric(),
      'staff_id': await getStaffId(),
      'dean_id': await getDeanId(),
    };
  }
}