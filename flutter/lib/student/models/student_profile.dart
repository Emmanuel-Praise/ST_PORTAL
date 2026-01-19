// lib/models/student_profile.dart
class StudentProfile {
  final String matricule;
  final String firstName;
  final String lastName;
  final String fullName;
  final String email;
  final String phone;
  final String address;
  final String faculty;
  final String department;
  final String level;
  final String? nickname;
  final String? displayName;
  final String? bio;
  final String? profilePhotoUrl;
  final bool showNicknameToClassmates;
  final bool showEmailToClassmates;
  final bool showPhoneToClassmates;

  StudentProfile({
    required this.matricule,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.address,
    required this.faculty,
    required this.department,
    required this.level,
    this.nickname,
    this.displayName,
    this.bio,
    this.profilePhotoUrl,
    required this.showNicknameToClassmates,
    required this.showEmailToClassmates,
    required this.showPhoneToClassmates,
  });

  factory StudentProfile.fromJson(Map<String, dynamic> json) {
    return StudentProfile(
      matricule: json['matricule'] ?? '',
      firstName: json['first_name'] ?? '',
      lastName: json['last_name'] ?? '',
      fullName: json['full_name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone']?.toString() ?? '',
      address: json['address'] ?? '',
      faculty: json['faculty'] ?? '',
      department: json['department'] ?? '',
      level: json['level'] ?? '',
      nickname: json['nickname'] ?? '',
      displayName: json['display_name'] ?? json['full_name'] ?? '',
      bio: json['bio'] ?? '',
      profilePhotoUrl: json['profile_photo_url'],
      showNicknameToClassmates: json['show_nickname_to_classmates'] ?? true,
      showEmailToClassmates: json['show_email_to_classmates'] ?? false,
      showPhoneToClassmates: json['show_phone_to_classmates'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'phone': phone.isNotEmpty ? int.tryParse(phone.replaceAll(RegExp(r'[^0-9]'), '')) : null,
      'address': address,
      'nickname': nickname,
      'bio': bio,
      'show_nickname_to_classmates': showNicknameToClassmates,
      'show_email_to_classmates': showEmailToClassmates,
      'show_phone_to_classmates': showPhoneToClassmates,
    };
  }

  StudentProfile copyWith({
    String? email,
    String? phone,
    String? address,
    String? nickname,
    String? bio,
    bool? showNicknameToClassmates,
    bool? showEmailToClassmates,
    bool? showPhoneToClassmates,
  }) {
    return StudentProfile(
      matricule: matricule,
      firstName: firstName,
      lastName: lastName,
      fullName: fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      faculty: faculty,
      department: department,
      level: level,
      nickname: nickname ?? this.nickname,
      displayName: (nickname?.isNotEmpty ?? false) ? nickname! : fullName,
      bio: bio ?? this.bio,
      profilePhotoUrl: profilePhotoUrl,
      showNicknameToClassmates: showNicknameToClassmates ?? this.showNicknameToClassmates,
      showEmailToClassmates: showEmailToClassmates ?? this.showEmailToClassmates,
      showPhoneToClassmates: showPhoneToClassmates ?? this.showPhoneToClassmates,
    );
  }
}