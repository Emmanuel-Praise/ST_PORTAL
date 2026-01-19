// lib/teacher/screens/models/assignment.dart
import 'package:catuc/teacher/serivices/json_utils.dart';

class Assignment {
  final int id;
  final int courseId;
  final String courseCode;
  final String courseName;
  final String title;
  final String description;
  final String? instructions;
  final int totalPoints;
  final DateTime dueDate;
  final DateTime? submissionDeadline;
  final DateTime createdAt;
  final bool isPublished;
  final bool isActive;
  final String? attachment;
  final String teacherName;
  
  // Computed properties
  final bool isOverdue;
  final int daysLeft;
  final int submissionsCount;
  final int pendingSubmissionsCount;
  
  // Formatted dates
  final String createdAtFormatted;
  final String dueDateFormatted;
  final String dueDateDisplay;

  Assignment({
    required this.id,
    required this.courseId,
    required this.courseCode,
    required this.courseName,
    required this.title,
    required this.description,
    this.instructions,
    required this.totalPoints,
    required this.dueDate,
    this.submissionDeadline,
    required this.createdAt,
    required this.isPublished,
    required this.isActive,
    this.attachment,
    required this.teacherName,
    required this.isOverdue,
    required this.daysLeft,
    required this.submissionsCount,
    required this.pendingSubmissionsCount,
    required this.createdAtFormatted,
    required this.dueDateFormatted,
    required this.dueDateDisplay,
  });

factory Assignment.fromJson(Map<String, dynamic> json) {
  return Assignment(
    id: JsonUtils.parseInt(json['id']),
    courseId: json['course'] is Map<String, dynamic>
        ? JsonUtils.parseInt(json['course']['id'])
        : JsonUtils.parseInt(json['course']),
    courseCode: JsonUtils.parseString(json['course_code']),
    courseName: JsonUtils.parseString(json['course_name']),
    title: JsonUtils.parseString(json['title']),
    description: JsonUtils.parseString(json['description']),
    instructions: JsonUtils.parseString(json['instructions']),
    totalPoints: JsonUtils.parseInt(json['total_points'], defaultValue: 100),
    dueDate: JsonUtils.parseDateTimeWithDefault(json['due_date'], DateTime.now()),
    submissionDeadline: JsonUtils.parseDateTime(json['submission_deadline']),
    createdAt: JsonUtils.parseDateTimeWithDefault(json['created_at'], DateTime.now()),
    isPublished: JsonUtils.parseBool(json['is_published'], defaultValue: true),
    isActive: JsonUtils.parseBool(json['is_active'], defaultValue: true),
    attachment: JsonUtils.parseString(json['attachment']),
    teacherName: JsonUtils.parseString(json['teacher_name']),
    isOverdue: JsonUtils.parseBool(json['is_overdue']),
    daysLeft: JsonUtils.parseInt(json['days_left']),
    submissionsCount: JsonUtils.parseInt(json['submissions_count']),
    pendingSubmissionsCount: JsonUtils.parseInt(json['pending_submissions_count']),
    createdAtFormatted: JsonUtils.parseString(json['created_at_formatted']),
    dueDateFormatted: JsonUtils.parseString(json['due_date_formatted']),
    dueDateDisplay: JsonUtils.parseString(json['due_date_display']),
  );
}
 
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'course': courseId,
      'course_code': courseCode,
      'course_name': courseName,
      'title': title,
      'description': description,
      'instructions': instructions,
      'total_points': totalPoints,
      'due_date': dueDate.toIso8601String(),
      'submission_deadline': submissionDeadline?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'is_published': isPublished,
      'is_active': isActive,
      'attachment': attachment,
      'teacher_name': teacherName,
    };
  }
}

class AssignmentSubmission {
  final int id;
  final int assignmentId;
  final String assignmentTitle;
  final int studentId;
  final String studentName;
  final String studentMatricule;
  final String? submittedFile;
  final String? submissionText;
  final DateTime? submittedAt;
  final double? grade;
  final int? pointsAwarded;
  final String? feedback;
  final DateTime? gradedAt;
  final int? gradedById;
  final bool isSubmitted;
  final bool isLate;
  final bool isGraded;
  final String submissionStatus;
  final String? submittedAtFormatted;

  AssignmentSubmission({
    required this.id,
    required this.assignmentId,
    required this.assignmentTitle,
    required this.studentId,
    required this.studentName,
    required this.studentMatricule,
    this.submittedFile,
    this.submissionText,
    this.submittedAt,
    this.grade,
    this.pointsAwarded,
    this.feedback,
    this.gradedAt,
    this.gradedById,
    required this.isSubmitted,
    required this.isLate,
    required this.isGraded,
    required this.submissionStatus,
    this.submittedAtFormatted,
  });

  factory AssignmentSubmission.fromJson(Map<String, dynamic> json) {
    return AssignmentSubmission(
      id: json['id'] ?? 0,
      assignmentId: json['assignment'] ?? 0,
      assignmentTitle: json['assignment_title'] ?? '',
      studentId: json['student'] ?? 0,
      studentName: json['student_name'] ?? '',
      studentMatricule: json['student_matricule'] ?? '',
      submittedFile: json['submitted_file'],
      submissionText: json['submission_text'],
      submittedAt: json['submitted_at'] != null 
          ? DateTime.parse(json['submitted_at'])
          : null,
      grade: json['grade'] != null ? double.tryParse(json['grade'].toString()) : null,
      pointsAwarded: json['points_awarded'],
      feedback: json['feedback'],
      gradedAt: json['graded_at'] != null 
          ? DateTime.parse(json['graded_at'])
          : null,
      gradedById: json['graded_by'],
      isSubmitted: json['is_submitted'] ?? false,
      isLate: json['is_late'] ?? false,
      isGraded: json['is_graded'] ?? false,
      submissionStatus: json['submission_status'] ?? 'pending',
      submittedAtFormatted: json['submitted_at_formatted'],
    );
  }
}