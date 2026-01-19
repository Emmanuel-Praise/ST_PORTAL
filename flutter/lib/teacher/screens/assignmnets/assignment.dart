// lib/teacher/models/assignment.dart - UPDATED
import 'dart:ui';

import 'package:flutter/material.dart' show Colors;

class Assignment {
  final int id;
  final int courseId;
  final String courseCode;
  final String courseName;
  final String title;
  final String description;
  final String? instructions;
  final DateTime dueDate;
  final DateTime? submissionDeadline;
  final int totalPoints;
  final bool isPublished;
  final bool isActive;
  final bool isOverdue;
  final int daysLeft;
  final int submissionsCount;
  final int pendingSubmissionsCount;
  final DateTime createdAt;
  final String? attachment;

  Assignment({
    required this.id,
    required this.courseId,
    required this.courseCode,
    required this.courseName,
    required this.title,
    required this.description,
    this.instructions,
    required this.dueDate,
    this.submissionDeadline,
    required this.totalPoints,
    required this.isPublished,
    required this.isActive,
    required this.isOverdue,
    required this.daysLeft,
    required this.submissionsCount,
    required this.pendingSubmissionsCount,
    required this.createdAt,
    this.attachment,
  });

  factory Assignment.fromJson(Map<String, dynamic> json) {
    return Assignment(
      id: json['id'] ?? 0,
      courseId: json['course'] is int ? json['course'] : (json['course']?['id'] ?? 0),
      courseCode: json['course_code'] ?? (json['course']?['code'] ?? ''),
      courseName: json['course_name'] ?? (json['course']?['name'] ?? ''),
      title: json['title'] ?? 'Untitled',
      description: json['description'] ?? '',
      instructions: json['instructions'],
      dueDate: json['due_date'] != null ? DateTime.parse(json['due_date']) : DateTime.now(),
      submissionDeadline: json['submission_deadline'] != null 
          ? DateTime.parse(json['submission_deadline']) 
          : null,
      totalPoints: json['total_points'] ?? 100,
      isPublished: json['is_published'] ?? true,
      isActive: json['is_active'] ?? true,
      isOverdue: json['is_overdue'] ?? false,
      daysLeft: json['days_left'] ?? 0,
      submissionsCount: json['submissions_count'] ?? 0,
      pendingSubmissionsCount: json['pending_submissions_count'] ?? 0,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
      attachment: json['attachment'],
    );
  }

  String get status {
    if (isOverdue) return 'Overdue';
    if (daysLeft == 0) return 'Due Today';
    if (daysLeft == 1) return 'Due Tomorrow';
    return 'Due in $daysLeft days';
  }

  Color get statusColor {
    if (isOverdue) return Colors.red;
    if (daysLeft == 0) return Colors.orange;
    if (daysLeft <= 2) return Colors.amber;
    return Colors.green;
  }
}