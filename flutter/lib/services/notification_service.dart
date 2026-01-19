// lib/student/services/notification_service.dart
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/services/auth_service.dart';

class NotificationService {
 static const String _baseUrl = '${BaseUrl.baseUrl}/api/studpage';
 
  final AuthService authService;

  NotificationService(this.authService);

  // Get all notifications
  Future<Map<String, dynamic>> getNotifications({bool unreadOnly = false}) async {
    try {
      final matric = await authService.getMatricForMessaging();
      final token = await authService.getToken();

      if (matric == null || token == null) {
        throw Exception('User not logged in');
      }

      String url = '$_baseUrl/notifications/?student_id=$matric';
      if (unreadOnly) {
        url += '&unread_only=true';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load notifications: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in getNotifications: $e');
      rethrow;
    }
  }

  // Get assignment notifications only
  Future<Map<String, dynamic>> getAssignmentNotifications() async {
    try {
      final matric = await authService.getMatricForMessaging();
      final token = await authService.getToken();

      if (matric == null || token == null) {
        throw Exception('User not logged in');
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/notifications/assignments/?student_id=$matric'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load assignment notifications: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in getAssignmentNotifications: $e');
      rethrow;
    }
  }

  // Mark notification as read
  Future<Map<String, dynamic>> markNotificationRead(int notificationId) async {
    try {
      final matric = await authService.getMatricForMessaging();
      final token = await authService.getToken();

      if (matric == null || token == null) {
        throw Exception('User not logged in');
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/notifications/$notificationId/read/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({
          'student_id': matric,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to mark notification as read: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in markNotificationRead: $e');
      rethrow;
    }
  }

  // Mark all notifications as read
  Future<Map<String, dynamic>> markAllNotificationsRead() async {
    try {
      final matric = await authService.getMatricForMessaging();
      final token = await authService.getToken();

      if (matric == null || token == null) {
        throw Exception('User not logged in');
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/notifications/mark-all-read/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({
          'student_id': matric,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to mark all notifications as read: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in markAllNotificationsRead: $e');
      rethrow;
    }
  }

  // Mark assignment as completed
  Future<Map<String, dynamic>> markAssignmentCompleted(int assignmentId) async {
    try {
      final matric = await authService.getMatricForMessaging();
      final token = await authService.getToken();

      if (matric == null || token == null) {
        throw Exception('User not logged in');
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/assignments/$assignmentId/mark-completed/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({
          'student_id': matric,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to mark assignment as completed: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in markAssignmentCompleted: $e');
      rethrow;
    }
  }

  // Delete notification
  Future<Map<String, dynamic>> deleteNotification(int notificationId) async {
    try {
      final matric = await authService.getMatricForMessaging();
      final token = await authService.getToken();

      if (matric == null || token == null) {
        throw Exception('User not logged in');
      }

      final response = await http.delete(
        Uri.parse('$_baseUrl/notifications/$notificationId/delete/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({
          'student_id': matric,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to delete notification: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in deleteNotification: $e');
      rethrow;
    }
  }
}