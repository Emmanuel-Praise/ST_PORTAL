// lib/registrar/models/registration_request.dart

class RegistrationRequest {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String faculty;
  final String department;
  final String level;
  final String matriculeProposed;
  final DateTime requestDate;
  String status; // "pending", "accepted", "rejected"

  RegistrationRequest({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.faculty,
    required this.department,
    required this.level,
    required this.matriculeProposed,
    required this.requestDate,
    this.status = "pending",
  });

  void accept() {
    status = "accepted";
  }

  void reject() {
    status = "rejected";
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'faculty': faculty,
      'department': department,
      'level': level,
      'matriculeProposed': matriculeProposed,
      'requestDate': requestDate.toIso8601String(),
      'status': status,
    };
  }

  // For displaying formatted date
  String get formattedDate {
    return "${requestDate.day}/${requestDate.month}/${requestDate.year}";
  }
}