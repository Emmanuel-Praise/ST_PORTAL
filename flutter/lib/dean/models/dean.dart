// lib/dean/models/dean.dart - COMPLETE MODEL
class Dean {
  final int id;
  final String deanId;
  final String firstName;
  final String lastName;
  final String title;
  final String gender;
  final String email;
  final String phone;
  final int facultyId;
  final String facultyName;
  final String facultyCode;
  final String fullName;
  final String initials;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Dean({
    required this.id,
    required this.deanId,
    required this.firstName,
    required this.lastName,
    required this.title,
    required this.gender,
    required this.email,
    required this.phone,
    required this.facultyId,
    required this.facultyName,
    required this.facultyCode,
    required this.fullName,
    required this.initials,
    this.createdAt,
    this.updatedAt,
  });

  factory Dean.fromJson(Map<String, dynamic> json) {
    // Parse faculty data
    final faculty = json['faculty'] is Map ? json['faculty'] : {};
    final facultyId = json['faculty_id'] ?? faculty['id'] ?? 0;
    final facultyName = json['faculty_name'] ?? faculty['name'] ?? 'Faculty';
    final facultyCode = json['faculty_code'] ?? faculty['code'] ?? '';
    
    // Parse dates
    DateTime? parseDate(dynamic date) {
      if (date == null) return null;
      if (date is DateTime) return date;
      if (date is String) {
        try {
          return DateTime.parse(date);
        } catch (e) {
          return null;
        }
      }
      return null;
    }

    return Dean(
      id: json['id'] ?? 0,
      deanId: json['dean_id']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Prof',
      gender: json['gender']?.toString() ?? 'M',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      facultyId: facultyId is int ? facultyId : int.tryParse(facultyId.toString()) ?? 0,
      facultyName: facultyName.toString(),
      facultyCode: facultyCode.toString(),
      fullName: json['full_name']?.toString() ?? 
                '${json['first_name'] ?? ''} ${json['last_name'] ?? ''}',
      initials: json['initials']?.toString() ?? 
                '${json['first_name']?.toString().isNotEmpty == true ? json['first_name'][0] : 'D'}'
                '${json['last_name']?.toString().isNotEmpty == true ? json['last_name'][0] : 'U'}',
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'dean_id': deanId,
      'first_name': firstName,
      'last_name': lastName,
      'title': title,
      'gender': gender,
      'email': email,
      'phone': phone,
      'faculty': facultyId,
      'faculty_name': facultyName,
      'full_name': fullName,
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'phone': phone,
    };
  }

  Dean copyWith({
    int? id,
    String? deanId,
    String? firstName,
    String? lastName,
    String? title,
    String? gender,
    String? email,
    String? phone,
    int? facultyId,
    String? facultyName,
    String? facultyCode,
    String? fullName,
    String? initials,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Dean(
      id: id ?? this.id,
      deanId: deanId ?? this.deanId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      title: title ?? this.title,
      gender: gender ?? this.gender,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      facultyId: facultyId ?? this.facultyId,
      facultyName: facultyName ?? this.facultyName,
      facultyCode: facultyCode ?? this.facultyCode,
      fullName: fullName ?? this.fullName,
      initials: initials ?? this.initials,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}