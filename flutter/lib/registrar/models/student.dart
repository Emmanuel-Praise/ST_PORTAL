class Student {
  final int id;
  final String matricule;
  final String fullName;
  final String email;
  final String phone;
  final String faculty;
  final String department;
  final String level;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Student({
    required this.id,
    required this.matricule,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.faculty,
    required this.department,
    required this.level,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

// In student.dart, update the _extractName method:

static String _extractName(dynamic data) {
  print('🔄 Student _extractName called with: $data (${data.runtimeType})');
  
  if (data == null) return 'Unknown';
  
  if (data is Map) {
    return data['name']?.toString() ?? 'Unknown';
  }
  
  if (data is String) {
    return data;
  }
  
  if (data is int) {
    // Return ID as string for now
    return 'ID: $data';
  }
  
  return data.toString();
}

// Also update the fromJson constructor to add debugging:

factory Student.fromJson(Map<String, dynamic> json) {
  print('🔄 Parsing Student JSON keys: ${json.keys.toList()}');
  
  // Extract first and last name from Django
  String firstName = json['first_name']?.toString() ?? '';
  String lastName = json['last_name']?.toString() ?? '';
  String fullName = json['full_name']?.toString() ?? '$firstName $lastName'.trim();
  
  // Debug print faculty/department
  print('🔍 Faculty field: ${json['faculty']} (${json['faculty'].runtimeType})');
  print('🔍 Faculty name field: ${json['faculty_name']}');
  print('🔍 Department field: ${json['department']} (${json['department'].runtimeType})');
  print('🔍 Department name field: ${json['department_name']}');
  
  // Extract faculty name (could be ID, Map, or String)
  String facultyName;
  if (json['faculty_name'] != null) {
    facultyName = json['faculty_name'].toString();
  } else {
    facultyName = _extractName(json['faculty']);
  }
  
  // Extract department name
  String departmentName;
  if (json['department_name'] != null) {
    departmentName = json['department_name'].toString();
  } else {
    departmentName = _extractName(json['department']);
  }
  
  // Handle phone - ensure string
  String phone;
  if (json['phone'] is int) {
    phone = json['phone'].toString();
  } else {
    phone = json['phone']?.toString() ?? '';
  }
  
  return Student(
    id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
    matricule: json['matricule']?.toString() ?? '',
    fullName: fullName,
    email: json['email']?.toString() ?? '',
    phone: phone,
    faculty: facultyName,
    department: departmentName,
    level: json['level']?.toString() ?? '100',
    isActive: json['is_active'] ?? true,
    createdAt: json['created_at'] != null 
        ? DateTime.tryParse(json['created_at'].toString()) 
        : null,
    updatedAt: json['updated_at'] != null 
        ? DateTime.tryParse(json['updated_at'].toString()) 
        : null,
  );
}

  // Convert TO Django JSON API format
  Map<String, dynamic> toJson() {
    // Split fullName into first and last for Django
    List<String> nameParts = fullName.split(' ');
    String firstName = nameParts.first;
    String lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';
    
    return {
      'id': id,
      'matricule': matricule,
      'first_name': firstName,  // Django expects snake_case
      'last_name': lastName,
      'email': email,
      'phone': phone,
      'address': faculty,  // Using faculty field for address temporarily
      'faculty': 1,  // Default faculty ID - you'll need to get actual ID
      'department': 1,  // Default department ID
      'level': level,
      'gender': 'M',  // Default gender
    };
  }

  // Helper to extract name from faculty/department (could be object, ID, or String)


  // Copy with method for updates
Student copyWith({
  int? id,
  String? matricule,
  String? fullName,
  String? email,
  String? phone,
  String? faculty,
  String? department,
  String? level,
}) {
  return Student(
    id: id ?? this.id,
    matricule: matricule ?? this.matricule,
    fullName: fullName ?? this.fullName,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    faculty: faculty ?? this.faculty,
    department: department ?? this.department,
    level: level ?? this.level,
  );
}

  // Convert to map for display (your existing method)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'matricule': matricule,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'faculty': faculty,
      'department': department,
      'level': level,
      'isActive': isActive,
    };
  }

  @override
  String toString() {
    return 'Student(id: $id, matricule: $matricule, name: $fullName)';
  }
}