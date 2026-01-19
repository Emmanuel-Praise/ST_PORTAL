class Group {
  final String id;
  final String uniqueId; // For searching/joining
  final String name;
  final String description;
  final String? imageUrl;
  final String createdBy;
  final DateTime createdAt;
  final List<GroupMember> members;
  final List<String> adminIds;
  final bool isPrivate;
  final String? password; // Optional password for private groups

  Group({
    required this.id,
    required this.uniqueId,
    required this.name,
    required this.description,
    required this.createdBy,
    required this.createdAt,
    this.imageUrl,
    this.members = const [],
    this.adminIds = const [],
    this.isPrivate = false,
    this.password,
  });

  Null get memberCount => null;
}

class GroupMember {
  final String userId;
  final String userName;
  final DateTime joinedAt;
  
  GroupMember({
    required this.userId,
    required this.userName,
    required this.joinedAt,
  });
}