import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';


class TeacherMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String content;
  final MessageType type;
  final DateTime timestamp;
  final bool isAnnouncement;
  final bool isPinned;
  final String? replyToId;
  final List<String> readBy;

  TeacherMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.content,
    this.type = MessageType.text,
    required this.timestamp,
    this.isAnnouncement = false,
    this.isPinned = false,
    this.replyToId,
    this.readBy = const [],
  });

  Color get bubbleColor {
    if (isAnnouncement) return Colors.orange.withOpacity(0.1);
    return AppColors.lightBackground;
  }

  Color get textColor {
    if (isAnnouncement) return Colors.orange[800]!;
    return AppColors.lightTextPrimary;
  }

  IconData get announcementIcon {
    if (isAnnouncement) return Icons.announcement;
    return Icons.message;
  }
}

enum MessageType {
  text,
  image,
  file,
  announcement,
  system,
}