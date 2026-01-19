// lib/livestream/services/livestream_service.dart
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class LivestreamService with ChangeNotifier {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/livestream';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  List<Map<String, dynamic>> _activeLivestreams = [];
  List<Map<String, dynamic>> get activeLivestreams => _activeLivestreams;

  // Get auth headers
  Future<Map<String, String>> _getAuthHeaders() async {
    final token = await _storage.read(key: 'auth_token');
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  // Start livestream
  Future<Map<String, dynamic>?> startLivestream({String? title}) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final headers = await _getAuthHeaders();
      final response = await http.post(
        Uri.parse('$_baseUrl/start/'),
        headers: headers,
        body: json.encode({
          'title': title ?? 'Live Stream',
        }),
      );

      print('Start livestream status: ${response.statusCode}');

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        _isLoading = false;
        notifyListeners();
        return data;
      } else {
        final errorData = json.decode(response.body);
        _error = errorData['error'] ?? 'Failed to start livestream';
        _isLoading = false;
        notifyListeners();
        return null;
      }
    } catch (e) {
      _error = 'Connection error: $e';
      print('❌ Start livestream error: $e');
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  // End livestream
  Future<bool> endLivestream() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final headers = await _getAuthHeaders();
      final response = await http.post(
        Uri.parse('$_baseUrl/end/'),
        headers: headers,
      );

      print('End livestream status: ${response.statusCode}');

      if (response.statusCode == 200) {
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        final errorData = json.decode(response.body);
        _error = errorData['error'] ?? 'Failed to end livestream';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Connection error: $e';
      print('❌ End livestream error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Get active livestreams
  Future<void> fetchActiveLivestreams() async {
    try {
      final headers = await _getAuthHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/active/'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _activeLivestreams = List<Map<String, dynamic>>.from(data['livestreams']);
        notifyListeners();
      }
    } catch (e) {
      print('❌ Fetch livestreams error: $e');
    }
  }

  // Join livestream
  Future<Map<String, dynamic>?> joinLivestream(int livestreamId) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final headers = await _getAuthHeaders();
      final response = await http.post(
        Uri.parse('$_baseUrl/$livestreamId/join/'),
        headers: headers,
      );

      print('Join livestream status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _isLoading = false;
        notifyListeners();
        return data;
      } else {
        final errorData = json.decode(response.body);
        _error = errorData['error'] ?? 'Failed to join livestream';
        _isLoading = false;
        notifyListeners();
        return null;
      }
    } catch (e) {
      _error = 'Connection error: $e';
      print('❌ Join livestream error: $e');
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  // Leave livestream
  Future<void> leaveLivestream(int livestreamId) async {
    try {
      final headers = await _getAuthHeaders();
      await http.post(
        Uri.parse('$_baseUrl/$livestreamId/leave/'),
        headers: headers,
      );
    } catch (e) {
      print('❌ Leave livestream error: $e');
    }
  }

  // Send comment
  Future<bool> sendComment(int livestreamId, String text) async {
    try {
      final headers = await _getAuthHeaders();
      final response = await http.post(
        Uri.parse('$_baseUrl/$livestreamId/comment/'),
        headers: headers,
        body: json.encode({'text': text}),
      );

      return response.statusCode == 201;
    } catch (e) {
      print('❌ Send comment error: $e');
      return false;
    }
  }

  // Get comments
  Future<List<Map<String, dynamic>>> getComments(int livestreamId) async {
    try {
      final headers = await _getAuthHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/$livestreamId/comments/'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['comments']);
      }
      return [];
    } catch (e) {
      print('❌ Get comments error: $e');
      return [];
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}