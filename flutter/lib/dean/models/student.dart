// lib/dean/models/simple_student.dart
class SimpleStudent {
  final int id;
  final String matricule;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String departmentName;
  final String level;

  SimpleStudent({
    required this.id,
    required this.matricule,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.departmentName,
    required this.level,
  });

  factory SimpleStudent.fromJson(Map<String, dynamic> json) {
    return SimpleStudent(
      id: json['id'] ?? 0,
      matricule: json['matricule']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      departmentName: json['department_name']?.toString() ?? 
                     (json['department'] is Map ? json['department']['name']?.toString() : '') ?? 'Department',
      level: json['level']?.toString() ?? '100',
    );
  }

  String get fullName => '$firstName $lastName';
}