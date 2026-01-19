// lib/teacher/screens/extra/models/course.dart
class Course {
  final int id;
  final String code;
  final String name;
  final String title;
  final String department;
  final String faculty;
  final int credits;
  final String hours;
  final String level;
  final int semester;
  final int studentCount;
  final Map<String, dynamic>? teacher;
  final int teacherId;

  Course({
    required this.id,
    required this.code,
    required this.name,
    required this.title,
    required this.department,
    required this.faculty,
    required this.credits,
    required this.hours,
    required this.level,
    required this.semester,
    required this.studentCount,
    this.teacher,
    required this.teacherId,
  });

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(
      id: json['id'] ?? 0,
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      title: json['title'] ?? json['name'] ?? '',
      department: json['department'] ?? '',
      faculty: json['faculty'] ?? '',
      credits: json['credits'] ?? 0,
      hours: json['hours'] ?? '',
      level: json['level'] ?? '100',
      semester: json['semester'] ?? 1,
      studentCount: json['student_count'] ?? 0,
       teacher: json['teacher'] is Map ? Map<String, dynamic>.from(json['teacher']) : null,
      teacherId: json['teacher'] is Map 
          ? (json['teacher']['id'] ?? 0)
          : (json['teacher_id'] ?? 0), // Parse teacher ID
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'title': title,
      'department': department,
      'faculty': faculty,
      'credits': credits,
      'hours': hours,
      'level': level,
      'semester': semester,
      'student_count': studentCount,
      'teacher': teacher,
    };
  }
}