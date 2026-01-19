// lib/teacher/screens/course/models/attendance.dart
// import 'dart:ui';

import 'package:flutter/material.dart';

class AttendanceRecord {
  final int id;
  final int courseId;
  final String courseCode;
  final String courseName;
  final DateTime date;
  final int totalStudents;
  final int presentCount;
  final int absentCount;
  final double percentage;
  final DateTime createdAt;

  AttendanceRecord({
    required this.id,
    required this.courseId,
    required this.courseCode,
    required this.courseName,
    required this.date,
    required this.totalStudents,
    required this.presentCount,
    required this.absentCount,
    required this.percentage,
    required this.createdAt,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: json['id'] ?? 0,
      courseId: json['course'] is int ? json['course'] : (json['course']?['id'] ?? 0),
      courseCode: json['course_code'] ?? '',
      courseName: json['course_name'] ?? '',
      date: DateTime.parse(json['date']),
      totalStudents: json['total_students'] ?? 0,
      presentCount: json['present_count'] ?? 0,
      absentCount: json['absent_count'] ?? 0,
      percentage: (json['percentage'] ?? 0).toDouble(),
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  String get dateFormatted {
    return '${date.day}/${date.month}/${date.year}';
  }

  String get percentageFormatted {
    return '${percentage.toStringAsFixed(1)}%';
  }

  Color get statusColor {
    if (percentage >= 75) return Colors.green;
    if (percentage >= 50) return Colors.orange;
    return Colors.red;
  }
}

class StudentAttendance {
  final int id;
  final int studentId;
  final String matricule;
  final String name;
  final String department;
  final bool isPresent;

  StudentAttendance({
    required this.id,
    required this.studentId,
    required this.matricule,
    required this.name,
    required this.department,
    required this.isPresent,
  });

  factory StudentAttendance.fromJson(Map<String, dynamic> json) {
    return StudentAttendance(
      id: json['id'] ?? 0,
      studentId: json['student_id'] ?? 0,
      matricule: json['matricule'] ?? '',
      name: json['name'] ?? '',
      department: json['department'] ?? '',
      isPresent: json['is_present'] ?? false,
    );
  }
}

class DepartmentAttendance {
  final String department;
  final List<StudentAttendance> students;
  int presentCount;
  int totalCount;
  double percentage;

  DepartmentAttendance({
    required this.department,
    required this.students,
  }) : 
    totalCount = students.length,
    presentCount = students.where((s) => s.isPresent).length,
    percentage = students.isNotEmpty ? (students.where((s) => s.isPresent).length / students.length * 100) : 0;

  String get percentageFormatted {
    return '${percentage.toStringAsFixed(1)}%';
  }
}