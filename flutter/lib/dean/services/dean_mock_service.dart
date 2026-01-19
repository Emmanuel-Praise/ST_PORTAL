// lib/dean/services/dean_mock_service.dart
import 'dart:async';
import '../models/course.dart';
import '../models/announcement.dart';

class DeanMockService {
  Future<List<Course>> getCourses() async {
    await Future.delayed(const Duration(seconds: 1));
    return List.generate(10, (index) {
      return Course(
        id: index + 1,
        code: 'CSC${100 + index}',
        name: ['Programming', 'Calculus', 'Physics', 'Chemistry', 'Biology'][index % 5],
        teacherName: 'Prof. Teacher ${index + 1}',
        teacherId: index + 1,
        departmentId: 1,
        departmentName: 'Computer Science',
        facultyId: 1,
        facultyName: 'Faculty of Science',
        hours: '${(index % 3 + 2)} Hours',
        credits: 3,
        level: '${(index % 5 + 1)}00',
      );
    });
  }

  Future<List<Announcement>> getAnnouncements() async {
    await Future.delayed(const Duration(seconds: 1));
    return List.generate(5, (index) {
      return Announcement(
        id: index + 1,
        title: 'Important Announcement ${index + 1}',
        message: 'This is an important announcement regarding the upcoming semester activities.',
        authorName: 'Prof. John Smith',
        authorId: 1,
        datePosted: DateTime.now().subtract(Duration(days: index * 2)),
        faculty: 'Faculty of Science',
      );
    });
  }

  Future<bool> createAnnouncement(String title, String message) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  Future<bool> createCourse(Course course) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }
}