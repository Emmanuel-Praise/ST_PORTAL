// lib/teacher/screens/models/resource.dart
class CourseResource {
  final int id;
  final int courseId;
  final String courseCode;
  final String courseName;
  final String title;
  final String? description;
  final String resourceType;
  final String? fileUrl;
  final String? fileName;
  final int fileSize;
  final String? url;
  final String? thumbnailUrl;
  final bool isPublished;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  // Computed properties
  final String fileSizeDisplay;
  final String iconName;
  final String createdAtFormatted;
  final String updatedAtFormatted;

  CourseResource({
    required this.id,
    required this.courseId,
    required this.courseCode,
    required this.courseName,
    required this.title,
    this.description,
    required this.resourceType,
    this.fileUrl,
    this.fileName,
    required this.fileSize,
    this.url,
    this.thumbnailUrl,
    required this.isPublished,
    required this.createdAt,
    required this.updatedAt,
    required this.fileSizeDisplay,
    required this.iconName,
    required this.createdAtFormatted,
    required this.updatedAtFormatted,
  });

  factory CourseResource.fromJson(Map<String, dynamic> json) {
    return CourseResource(
      id: json['id'] ?? 0,
      courseId: json['course'] is Map 
          ? (json['course']['id'] ?? 0)
          : (json['course'] ?? 0),
      courseCode: json['course_code'] ?? '',
      courseName: json['course_name'] ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      resourceType: json['resource_type'] ?? 'file',
      fileUrl: json['file_url'],
      fileName: json['file_name'],
      fileSize: json['file_size'] is int ? json['file_size'] : 0,
      url: json['url'],
      thumbnailUrl: json['thumbnail_url'],
      isPublished: json['is_published'] ?? true,
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updated_at'] ?? DateTime.now().toIso8601String()),
      fileSizeDisplay: json['file_size_display'] ?? '0 B',
      iconName: json['icon_name'] ?? 'file',
      createdAtFormatted: json['created_at_formatted'] ?? '',
      updatedAtFormatted: json['updated_at_formatted'] ?? '',
    );
  }
}