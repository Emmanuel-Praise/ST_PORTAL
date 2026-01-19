class Course {
  final int id;
  final String code;
  final String name;
  final String teacherName;
  final int teacherId;
  final int departmentId;
  final String departmentName;
  final int facultyId;
  final String facultyName;
  final String hours;
  final int credits;
  final String level;

  Course({
    required this.id,
    required this.code,
    required this.name,
    required this.teacherName,
    required this.teacherId,
    required this.departmentId,
    required this.departmentName,
    required this.facultyId,
    required this.facultyName,
    required this.hours,
    required this.credits,
    required this.level,
  });

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(
      id: json['id'],
      code: json['code'],
      name: json['name'],
      teacherName: json['teacher_name'] ?? 'Unknown Teacher',
      teacherId: json['teacher'],
      departmentId: json['department'],
      departmentName: json['department_name'] ?? 'Department',
      facultyId: json['faculty'],
      facultyName: json['faculty_name'] ?? 'Faculty',
      hours: json['hours'] ?? '3 Hours',
      credits: json['credits'] ?? 3,
      level: json['level'] ?? '100',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'name': name,
      'teacher': teacherId,
      'department': departmentId,
      'faculty': facultyId,
      'hours': hours,
      'credits': credits,
      'level': level,
    };
  }
}