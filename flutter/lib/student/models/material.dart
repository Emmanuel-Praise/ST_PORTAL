// lib/student/models/material.dart
import 'package:flutter/material.dart';

class CourseMaterial {
  final int id;
  final String title;
  final String description;
  final String resourceType;
  final String? fileName;
  final String? fileSize;
  final String? url;
  final String? thumbnailUrl;
  final String iconName;
  final String createdAt;
  final Map<String, dynamic> teacher;
  final String? downloadUrl;
  final Map<String, dynamic>? videoDetails;
  
  CourseMaterial({
    required this.id,
    required this.title,
    required this.description,
    required this.resourceType,
    this.fileName,
    this.fileSize,
    this.url,
    this.thumbnailUrl,
    required this.iconName,
    required this.createdAt,
    required this.teacher,
    this.downloadUrl,
    this.videoDetails,
  });
  
  factory CourseMaterial.fromJson(Map<String, dynamic> json) {
    return CourseMaterial(
      id: json['id'] ?? 0,
      title: json['title'] ?? 'Untitled Resource',
      description: json['description'] ?? '',
      resourceType: json['resource_type'] ?? 'file',
      fileName: json['file_name'],
      fileSize: json['file_size'],
      url: json['url'],
      thumbnailUrl: json['thumbnail_url'],
      iconName: json['icon_name'] ?? 'file',
      createdAt: json['created_at'] ?? 'Unknown date',
      teacher: Map<String, dynamic>.from(json['teacher'] ?? {}),
      downloadUrl: json['download_url'],
      videoDetails: json['video_details'] != null 
          ? Map<String, dynamic>.from(json['video_details'])
          : null,
    );
  }
  
  bool get isVideo => resourceType == 'video' || url != null;
  bool get isDownloadable => downloadUrl != null && resourceType != 'video' && resourceType != 'link';
}