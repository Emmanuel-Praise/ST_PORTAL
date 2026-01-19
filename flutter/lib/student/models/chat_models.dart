class Chat {
  final String id;
  final String name;
  final String? lastMessage;
  final String? lastMessageTime;
  final String? profileImage;
  final bool isGroup;
  final int unreadCount;
  final bool isPinned;

  Chat({
    required this.id,
    required this.name,
    this.lastMessage,
    this.lastMessageTime,
    this.profileImage,
    this.isGroup = false,
    this.unreadCount = 0,
    this.isPinned = false,
  });
}