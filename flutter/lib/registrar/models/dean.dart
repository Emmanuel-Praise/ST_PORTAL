// dean.dart - FIXED VERSION WITH BETTER ERROR HANDLING
class Dean {
  final int id;
  final String deanId;
  final String fullName;
  final String email;
  final String phone;
  final String faculty; // Store as string for display
  final int facultyId; // Store as int for API
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Dean({
    required this.id,
    required this.deanId,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.faculty,
    required this.facultyId,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  // Convert FROM Django JSON WITH BETTER ERROR HANDLING
  factory Dean.fromJson(Map<String, dynamic> json) {
    try {
      print('🔄 Parsing Dean JSON keys: ${json.keys.toList()}');
      
      // Debug print to see what we're getting
      print('📋 Dean raw data:');
      json.forEach((key, value) {
        print('  $key: $value (${value.runtimeType})');
      });

      // Safely extract name fields
      String firstName = json['first_name']?.toString()?.trim() ?? '';
      String lastName = json['last_name']?.toString()?.trim() ?? '';
      String title = json['title']?.toString()?.trim() ?? 'Prof';
      
      // Get full name - check multiple possible fields
      String fullName = json['full_name']?.toString()?.trim() ?? 
                        (firstName.isNotEmpty || lastName.isNotEmpty 
                          ? '$title $firstName $lastName'.trim() 
                          : json['dean_id']?.toString() ?? 'Unknown Dean');

      // Handle faculty - EXTRACT BOTH NAME AND ID
      dynamic facultyData = json['faculty'];
      String facultyName = 'Unknown Faculty';
      int facultyId = 0;
      
      if (facultyData is Map) {
        // Faculty is an object
        facultyName = facultyData['name']?.toString()?.trim() ?? 
                      json['faculty_name']?.toString()?.trim() ?? 
                      'Unknown Faculty';
        facultyId = facultyData['id'] is int ? facultyData['id'] : 
                    int.tryParse(facultyData['id']?.toString() ?? '0') ?? 0;
      } else if (json['faculty_name'] != null) {
        // We have faculty_name field
        facultyName = json['faculty_name'].toString().trim();
        facultyId = json['faculty_id'] is int ? json['faculty_id'] : 
                    int.tryParse(json['faculty_id']?.toString() ?? '0') ?? 0;
      } else if (json['faculty_id'] != null) {
        // We have faculty_id field
        facultyId = json['faculty_id'] is int ? json['faculty_id'] : 
                    int.tryParse(json['faculty_id']?.toString() ?? '0') ?? 0;
        facultyName = 'Faculty ID: $facultyId';
      } else if (facultyData is int) {
        // Faculty is just an ID
        facultyId = facultyData;
        facultyName = 'Faculty ID: $facultyId';
      } else if (facultyData is String) {
        // Faculty is a string (maybe name or ID)
        if (int.tryParse(facultyData) != null) {
          // It's a numeric string
          facultyId = int.parse(facultyData);
          facultyName = 'Faculty ID: $facultyId';
        } else {
          // It's a name
          facultyName = facultyData;
          facultyId = 0; // Unknown ID
        }
      }
      
      // Handle phone - ensure it's string
      String phone;
      if (json['phone'] is int) {
        phone = json['phone'].toString();
      } else if (json['phone'] is String) {
        phone = json['phone'];
      } else {
        phone = '';
      }

      // Handle ID
      int id;
      if (json['id'] is int) {
        id = json['id'];
      } else {
        id = int.tryParse(json['id']?.toString() ?? '0') ?? 0;
      }

      // Handle deanId
      String deanId = json['dean_id']?.toString()?.trim() ?? '';

      // Handle email
      String email = json['email']?.toString()?.trim() ?? '';

      return Dean(
        id: id,
        deanId: deanId,
        fullName: fullName,
        email: email,
        phone: phone,
        faculty: facultyName,
        facultyId: facultyId,
        isActive: json['is_active'] ?? true,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'].toString()) 
            : null,
        updatedAt: json['updated_at'] != null
            ? DateTime.tryParse(json['updated_at'].toString())
            : null,
      );
    } catch (e, stackTrace) {
      print('❌ ERROR in Dean.fromJson: $e');
      print('❌ Stack trace: $stackTrace');
      print('❌ Problematic JSON: $json');
      
      // Return a default Dean with all required fields
      return Dean(
        id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
        deanId: json['dean_id']?.toString()?.trim() ?? 'ERROR',
        fullName: 'Error Loading Dean',
        email: '',
        phone: '',
        faculty: 'Error Faculty',
        facultyId: 0,
        isActive: false,
      );
    }
  }

  // Convert TO Django JSON
  Map<String, dynamic> toJson() {
    List<String> nameParts = fullName.split(' ');
    String title = 'Prof'; // Default for deans
    String firstName = '';
    String lastName = '';

    if (nameParts.isNotEmpty) {
      if (['Dr', 'Prof', 'Mr', 'Mrs'].contains(nameParts[0])) {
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
      'dean_id': deanId,
      'title': title,
      'first_name': firstName.isNotEmpty ? firstName : 'Unknown',
      'last_name': lastName.isNotEmpty ? lastName : 'Dean',
      'email': email,
      'phone': phone,
      'faculty': facultyId, // Use the facultyId
      'gender': 'M', // Default
    };
  }

  // Copy with method
  Dean copyWith({
    int? id,
    String? deanId,
    String? fullName,
    String? email,
    String? phone,
    String? faculty,
    int? facultyId,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Dean(
      id: id ?? this.id,
      deanId: deanId ?? this.deanId,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      faculty: faculty ?? this.faculty,
      facultyId: facultyId ?? this.facultyId,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Convert to map for display
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'deanId': deanId,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'faculty': faculty,
      'facultyId': facultyId,
      'isActive': isActive,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'Dean(id: $id, deanId: $deanId, name: $fullName, facultyId: $facultyId, faculty: $faculty)';
  }
}