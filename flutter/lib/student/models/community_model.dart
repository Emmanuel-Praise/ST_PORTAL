class Community {
  final String id;
  final String name;
  final String courseCode;
  final String description;
  final String? imageUrl;
  final String createdBy;
  final DateTime createdAt;
  final List<CommunityMember> members;
  final List<CommunityGroup> groups;
  final bool isCourseCommunity;

  Community({
    required this.id,
    required this.name,
    required this.courseCode,
    required this.description,
    required this.createdBy,
    required this.createdAt,
    this.imageUrl,
    this.members = const [],
    this.groups = const [],
    this.isCourseCommunity = true,
  });

  Null get hasAnnouncements => null;

  Null get memberCount => null;
}

class CommunityMember {
  final String userId;
  final String userName;
  final String role; // 'admin', 'member', 'moderator'
  
  CommunityMember({
    required this.userId,
    required this.userName,
    this.role = 'member',
  });
}

class CommunityGroup {
  final String id;
  final String name;
  final String description;
  final bool isAnnouncementGroup;
  final DateTime createdAt;
  final String createdBy;
  final List<String> memberIds;
  final String communityId;

  CommunityGroup({
    required this.id,
    required this.name,
    required this.description,
    required this.communityId,
    required this.createdBy,
    required this.createdAt,
    this.isAnnouncementGroup = false,
    this.memberIds = const [],
  });
}