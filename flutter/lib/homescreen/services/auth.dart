import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String _tokenKey = 'auth_token';
  static const String _matriculeKey = 'user_matricule';
  static const String _userRoleKey = 'user_role';
  static const String _userNameKey = 'user_name';
  static const String _isLoggedInKey = 'is_logged_in';

  // Save login data (for student login)
  static Future<void> saveLoginData(String token, String matricule, String role, String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_matriculeKey, matricule);
    await prefs.setString(_userRoleKey, role);
    await prefs.setString(_userNameKey, name);
    await prefs.setBool(_isLoggedInKey, true);
  }

  // Save student login data from API response
  static Future<void> saveStudentLogin(Map<String, dynamic> loginData) async {
    final prefs = await SharedPreferences.getInstance();
    final token = loginData['token'];
    final user = loginData['user'];
    
    if (token != null && user != null) {
      await prefs.setString(_tokenKey, token);
      await prefs.setString(_matriculeKey, user['matricule'] ?? '');
      await prefs.setString(_userRoleKey, user['role'] ?? 'student');
      await prefs.setString(_userNameKey, '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim());
      await prefs.setBool(_isLoggedInKey, true);
    }
  }

  // Check if user is logged in
  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isLoggedInKey) ?? false;
  }

  // Get stored token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // Get stored matricule
  static Future<String?> getMatricule() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_matriculeKey);
  }

  // Get user role
  static Future<String?> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userRoleKey);
  }

  // Get user name
  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  // Logout
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_matriculeKey);
    await prefs.remove(_userRoleKey);
    await prefs.remove(_userNameKey);
    await prefs.setBool(_isLoggedInKey, false);
  }

  // Clear all auth data
  static Future<void> clearAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}