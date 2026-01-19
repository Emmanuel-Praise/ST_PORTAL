class Teacher {
  final int id;
  final String teacherId;
  final String fullName;
  final String email;
  final String phone;
  final String faculty;
  final String department;
  final List<String> courses;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Teacher({
    required this.id,
    required this.teacherId,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.faculty,
    required this.department,
    required this.courses,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

// In teacher.dart, update the _extractName method:

static String _extractName(dynamic jsonField) {
  print('🔄 Teacher _extractName called with: $jsonField (${jsonField.runtimeType})');
  
  if (jsonField == null) return '';
  
  if (jsonField is Map<String, dynamic>) {
    return jsonField['name']?.toString() ?? '';
  }
  
  if (jsonField is String) {
    return jsonField;
  }
  
  if (jsonField is int) {
    return 'ID: $jsonField';
  }
  
  return jsonField.toString();
}

// Update fromJson constructor:

factory Teacher.fromJson(Map<String, dynamic> json) {
  print('🔄 Parsing Teacher JSON keys: ${json.keys.toList()}');
  
  // Debug print to see what we're getting
  print('📋 Teacher raw data:');
  json.forEach((key, value) {
    print('  $key: $value (${value.runtimeType})');
  });

  String firstName = json['first_name']?.toString() ?? '';
  String lastName = json['last_name']?.toString() ?? '';
  String title = json['title']?.toString() ?? '';
  
  String fullName = json['full_name']?.toString() ?? 
                    (firstName.isNotEmpty || lastName.isNotEmpty 
                      ? '$title $firstName $lastName'.trim() 
                      : '');

  // Handle faculty
  String facultyName;
  if (json['faculty_name'] != null) {
    facultyName = json['faculty_name'].toString();
  } else {
    facultyName = _extractName(json['faculty']);
  }

  // Handle department
  String departmentName;
  if (json['department_name'] != null) {
    departmentName = json['department_name'].toString();
  } else {
    departmentName = _extractName(json['department']);
  }

  // Handle phone
  String phone;
  if (json['phone'] is int) {
    phone = json['phone'].toString();
  } else {
    phone = json['phone']?.toString() ?? '';
  }

  return Teacher(
    id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
    teacherId: json['teacher_id']?.toString() ?? '',
    fullName: fullName,
    email: json['email']?.toString() ?? '',
    phone: phone,
    faculty: facultyName,
    department: departmentName,
    courses: json['courses_teaching'] != null
        ? (json['courses_teaching'] as String)
              .split(',')
              .map((c) => c.trim())
              .where((c) => c.isNotEmpty)
              .toList()
        : [],
    isActive: json['is_active'] ?? true,
    createdAt: json['created_at'] != null
        ? DateTime.tryParse(json['created_at'].toString())
        : null,
    updatedAt: json['updated_at'] != null
        ? DateTime.tryParse(json['updated_at'].toString())
        : null,
  );
}

  // Convert TO Django JSON
  Map<String, dynamic> toJson() {
    List<String> nameParts = fullName.split(' ');
    String title = 'Mr';
    String firstName = '';
    String lastName = '';

    if (nameParts.isNotEmpty) {
      if (['Dr', 'Prof', 'Mr', 'Mrs', 'Miss'].contains(nameParts[0])) {
        title = nameParts[0];
        if (nameParts.length > 1) firstName = nameParts[1];
        if (nameParts.length > 2) lastName = nameParts.sublist(2).join(' ');
      } else {
        firstName = nameParts.first;
        lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';
      }
    }

    return {
      'id': id,
      'teacher_id': teacherId,
      'title': title,
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'phone': phone,
      'faculty': 1, // Default faculty ID
      'department': 1, // Default department ID
      'courses_teaching': courses.join(', '),
      'gender': 'M', // Default
    };
  }

  Teacher copyWith({
    int? id,
    String? teacherId,
    String? fullName,
    String? email,
    String? phone,
    String? faculty,
    String? department,
    List<String>? courses,
  }) {
    return Teacher(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      faculty: faculty ?? this.faculty,
      department: department ?? this.department,
      courses: courses ?? this.courses,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'teacherId': teacherId,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'faculty': faculty,
      'department': department,
      'courses': courses,
      'isActive': isActive,
    };
  }

  @override
  String toString() {
    return 'Teacher(id: $id, teacherId: $teacherId, name: $fullName)';
  }
}
