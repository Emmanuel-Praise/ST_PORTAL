

// lib/dean/utils/helpers.dart
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';

class DeanHelpers {
  static String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
  
  static String formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
  
  static Color getLevelColor(String level) {
    switch (level) {
      case '100':
        return Colors.blue;
      case '200':
        return Colors.green;
      case '300':
        return Colors.orange;
      case '400':
        return Colors.purple;
      case '500':
        return Colors.red;
      default:
        return AppColors.primaryBlue;
    }
  }
  
  static String getInitials(String firstName, String lastName) {
    if (firstName.isEmpty || lastName.isEmpty) return '??';
    return '${firstName[0]}${lastName[0]}'.toUpperCase();
  }
  
  static void showSuccessMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }
  
  static void showErrorMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}