// lib/utils/display_utils.dart - SIMPLIFIED
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DisplayUtils {
  static Future<bool> isViewerStudent() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('role');
    return role == 'student';
  }

  static Future<String?> getViewerRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('role');
  }

  static Future<String> getDisplayName({
    required String firstName,
    required String lastName,
    required String userRole,
    String? nickname,
    String? title,
  }) async {
    final viewerIsStudent = await isViewerStudent();
    
    // If viewer is student and user is student, show nickname
    if (viewerIsStudent && userRole == 'student' && nickname != null && nickname.isNotEmpty) {
      return nickname;
    }
    
    // For teachers, add title
    if (userRole == 'teacher' && title != null && title.isNotEmpty) {
      return '$title $firstName $lastName'.trim();
    }
    
    // Default: full name
    return '$firstName $lastName'.trim();
  }

  static String getInitials(String displayName) {
    if (displayName.isEmpty) return '?';
    
    final parts = displayName.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (displayName.length >= 2) {
      return displayName.substring(0, 2).toUpperCase();
    } else {
      return displayName[0].toUpperCase();
    }
  }

  static Color getAvatarColor(String name) {
    final colors = [
      Colors.blue,
      Colors.red,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.pink,
      Colors.indigo,
    ];
    
    final hash = name.hashCode.abs();
    return colors[hash % colors.length];
  }

  static String getUserTypeLabel(String? role) {
    if (role == 'dean') {
      return 'DEAN';
    } else if (role == 'staff') {
      return 'STAFF';
    } else if (role == 'teacher') {
      return 'TEACHER';
    }
    return 'STUDENT';
  }

  static Color getUserTypeColor(String? role) {
    if (role == 'dean') {
      return Colors.purple;
    } else if (role == 'staff' || role == 'teacher') {
      return Colors.orange;
    }
    return Colors.blue;
  }

  static String getUserTypeInitial(String? role) {
    if (role == 'dean') {
      return 'D';
    } else if (role == 'staff') {
      return 'S';
    } else if (role == 'teacher') {
      return 'T';
    }
    return 'S';
  }
}