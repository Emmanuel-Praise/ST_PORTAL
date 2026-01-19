class Teacher {
  final int id;
  final String teacherId;
  final String firstName;
  final String lastName;
  final String title;
  final String gender;
  final String email;
  final String phone;
  final int facultyId;
  final String facultyName;

  Teacher({
    required this.id,
    required this.teacherId,
    required this.firstName,
    required this.lastName,
    required this.title,
    required this.gender,
    required this.email,
    required this.phone,
    required this.facultyId,
    required this.facultyName,
  });

  factory Teacher.fromJson(Map<String, dynamic> json) {
    return Teacher(
      id: json['id'],
      teacherId: json['teacher_id'],
      firstName: json['first_name'],
      lastName: json['last_name'],
      title: json['title'] ?? 'Mr',
      gender: json['gender'] ?? 'M',
      email: json['email'],
      phone: json['phone'].toString(),
      facultyId: json['faculty'] is int ? json['faculty'] : json['faculty_id'],
      facultyName: json['faculty_name'] ?? 'Faculty',
    );
  }

  String get fullName => '$title $firstName $lastName';
}