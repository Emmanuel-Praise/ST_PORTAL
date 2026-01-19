import 'package:flutter/material.dart';

class AppColors {
  // Brand colors (same in light & dark)
  static const Color primaryBlue = Color.fromARGB(255, 4, 0, 255);
  static const Color primaryYellow = Color.fromARGB(255, 181, 184, 0);

  // Light theme colors
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);

  // Dark theme colors
  static const Color darkBackground = Color.fromARGB(255, 5, 5, 5);
  static const Color darkSurface = Color.fromARGB(255, 34, 33, 33);
  static const Color darkTextPrimary = Color(0xFFE5E7EB);
  static const Color darkTextSecondary = Color(0xFF9CA3AF);
}
// The directory of the colors is
// import 'package:catuc/theme/app_colors.dart'
