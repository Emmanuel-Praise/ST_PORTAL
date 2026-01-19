
class Student {
  String? id;
  String matricule;
  String firstName;
  String lastName;
  String fullName; // Added: Full name as on birth certificate
  String gender;
  String email;
  String phone;
  String address;
  String faculty; // This will hold faculty ID
  String department; // This will hold department ID
  String level;
  String password; // Added: Password field for direct registration
  String confirmPassword; // Added: Confirm password
  String registrationType; // 'old' or 'new'
  String? status; // 'PENDING', 'APPROVED', 'REJECTED', 'ACTIVE'

  Student({
    this.id,
    required this.matricule,
    required this.firstName,
    required this.lastName,
    required this.fullName, // Added
    required this.gender,
    required this.email,
    required this.phone,
    required this.address,
    required this.faculty,
    required this.department,
    required this.level,
    required this.password, // Added
    required this.confirmPassword, // Added
    required this.registrationType,
    this.status = 'PENDING',
  });

  Map<String, dynamic> toJson() {
  final Map<String, dynamic> data = <String, dynamic>{};
  data['first_name'] = firstName;
  data['last_name'] = lastName;
  data['full_name'] = fullName;
  data['gender'] = gender;
  data['email'] = email;
  data['phone'] = phone;
  data['address'] = address;
  data['faculty_id'] = faculty;
  data['department_id'] = department;
  data['level'] = level;
  data['password'] = password;
  data['confirm_password'] = confirmPassword;
  data['registration_type'] = registrationType;
  
  // Only add matricule if it's an old student
  if (registrationType == 'old' && matricule.isNotEmpty) {
    data['matricule'] = matricule;
  }
  
  return data;
}

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id']?.toString(),
      matricule: json['matricule'] ?? '',
      firstName: json['first_name'] ?? '',
      lastName: json['last_name'] ?? '',
      fullName: json['full_name'] ?? '', // Added
      gender: json['gender'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      address: json['address'] ?? '',
      faculty: json['faculty']?.toString() ?? json['faculty_id']?.toString() ?? '',
      department: json['department']?.toString() ?? json['department_id']?.toString() ?? '',
      level: json['level'] ?? '',
      password: json['password'] ?? '', // Added
      confirmPassword: json['confirm_password'] ?? '', // Added
      registrationType: json['registration_type']?.toLowerCase() ?? 'old',
      status: json['status'] ?? 'PENDING',
    );
  }
}

// Faculty model for dropdown
class Faculty {
  final String id;
  final String name;
  final String code;

  Faculty({
    required this.id,
    required this.name,
    required this.code,
  });

  factory Faculty.fromJson(Map<String, dynamic> json) {
    return Faculty(
      id: json['id'].toString(),
      name: json['name'],
      code: json['code'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
    };
  }
}

// Department model for dropdown
class Department {
  final String id;
  final String name;
  final String code;
  final String facultyId;

  Department({
    required this.id,
    required this.name,
    required this.code,
    required this.facultyId,
  });

  factory Department.fromJson(Map<String, dynamic> json) {
    return Department(
      id: json['id'].toString(),
      name: json['name'],
      code: json['code'] ?? '',
      facultyId: json['faculty_id']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'faculty_id': facultyId,
    };
  }
}
