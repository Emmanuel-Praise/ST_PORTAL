import 'package:catuc/teacher/screens/messaging/models/teacher_chat.dart';

class TeacherGroup {
  final String id;
  final String name;
  final String? courseId;
  final String? courseCode;
  final String teacherId;
  final List<String> admins;
  final List<String> members;
  final String groupIdCode;
  final ChatType type;
  final String? description;
  final String? avatarUrl;
  final DateTime createdAt;
  final Map<String, dynamic> settings;
  final List<String> mutedUsers;
  final List<String> pinnedMessages;
  final bool joinByApproval;

  TeacherGroup({
    required this.id,
    required this.name,
    this.courseId,
    this.courseCode,
    required this.teacherId,
    this.admins = const [],
    required this.members,
    required this.groupIdCode,
    required this.type,
    this.description,
    this.avatarUrl,
    required this.createdAt,
    this.settings = const {},
    this.mutedUsers = const [],
    this.pinnedMessages = const [],
    this.joinByApproval = true,
  });

  // Teacher permission checks
  bool isAdmin(String userId) => teacherId == userId || admins.contains(userId);
  
  bool canEditGroup(String userId) => isAdmin(userId);
  
  bool canRemoveMember(String userId, String targetId) {
    if (targetId == teacherId) return false;
    if (userId == teacherId) return true;
    if (admins.contains(userId) && !admins.contains(targetId)) return true;
    return false;
  }
  
  bool canPinMessages(String userId) => isAdmin(userId);
  
  bool canMuteUser(String userId, String targetId) => 
      targetId != teacherId && isAdmin(userId);
  
  bool isUserMuted(String userId) => mutedUsers.contains(userId);
}