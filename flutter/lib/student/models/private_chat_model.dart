class PrivateChat {
  final String id;
  final String user1Id;
  final String user1Name;
  final String user2Id;
  final String user2Name;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final bool hasUnreadMessages;
  final DateTime createdAt;

  const PrivateChat({
    required this.id,
    required this.user1Id,
    required this.user1Name,
    required this.user2Id,
    required this.user2Name,
    this.lastMessage,
    this.lastMessageTime,
    this.hasUnreadMessages = false,
    required this.createdAt,
  });
}