import 'package:flutter/material.dart';

class TeacherSchedule {
  final String id;
  final String courseId;
  final String courseCode;
  final String courseName;
  final String dayOfWeek; // Monday, Tuesday, etc.
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final String location;
  final String type; // Lecture, Lab, Office Hours, Meeting
  final bool isRecurring;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? note;

  TeacherSchedule({
    required this.id,
    required this.courseId,
    required this.courseCode,
    required this.courseName,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.location,
    required this.type,
    this.isRecurring = true,
    this.startDate,
    this.endDate,
    this.note,
  });

  String get timeRange {
    return '${startTime.format12Hour()} - ${endTime.format12Hour()}';
  }

  int get dayIndex {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days.indexOf(dayOfWeek);
  }
}

extension TimeOfDayExtension on TimeOfDay {
  String format12Hour() {
    final hour = this.hourOfPeriod;
    final minute = this.minute.toString().padLeft(2, '0');
    final period = this.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  int get hourOfPeriod {
    if (hour == 0) return 12;
    if (hour > 12) return hour - 12;
    return hour;
  }

  DayPeriod get period {
    return hour < 12 ? DayPeriod.am : DayPeriod.pm;
  }
}

enum DayPeriod { am, pm }