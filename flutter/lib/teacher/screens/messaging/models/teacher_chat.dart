class TeacherChat {
  final String id;
  final ChatType type;
  final String name;
  final String? courseCode;
  final String? courseId;
  final String? avatarUrl;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final int unreadCount;
  final bool isMuted;
  final bool isPinned;
  final DateTime createdAt;
  
  // Teacher-specific fields
  final bool isAdmin;
  final String? groupIdCode;
  final int memberCount;
  final List<String> admins;

  TeacherChat({
    required this.id,
    required this.type,
    required this.name,
    this.courseCode,
    this.courseId,
    this.avatarUrl,
    this.lastMessage,
    this.lastMessageTime,
    this.unreadCount = 0,
    this.isMuted = false,
    this.isPinned = false,
    required this.createdAt,
    
    // Teacher fields
    this.isAdmin = false,
    this.groupIdCode,
    this.memberCount = 0,
    this.admins = const [],
  });

  bool get isCourseGroup => type == ChatType.course && courseId != null;
  bool get isCustomGroup => type == ChatType.group && !isCourseGroup;
  bool get isPrivate => type == ChatType.private;

  String get subtitle {
    if (lastMessage != null) {
      return lastMessage!;
    }
    if (isCourseGroup) {
      return 'Course group • $memberCount students';
    }
    if (isCustomGroup) {
      return 'Group • $memberCount members';
    }
    return 'Private chat';
  }
}

enum ChatType {
  private,
  group,
  course,
  room,
}