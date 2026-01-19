// lib/student/models/ca_mark.dart
import 'package:catuc/student/services/ca_marks_service.dart';

class CAMark {
  final String name;
  final double obtained;
  final double total;
  final DateTime date;
  final double percentage;
  
  CAMark({
    required this.name,
    required this.obtained,
    required this.total,
    required this.date,
    required this.percentage,
  });
  
  factory CAMark.fromJson(Map<String, dynamic> json) {
    return CAMark(
      name: json['name'] ?? 'Unnamed Assessment',
      obtained: (json['obtained'] ?? 0).toDouble(),
      total: (json['total'] ?? 1).toDouble(),
      date: CAMarksService.parseDate(json['date'] ?? DateTime.now().toIso8601String()),
      percentage: (json['percentage'] ?? 0).toDouble(),
    );
  }
}