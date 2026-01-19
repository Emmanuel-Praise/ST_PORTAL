// lib/student/screens/messages/data/chat_data.dart - COMPLETE & CORRECTED
import 'package:flutter/material.dart';

import 'user_data.dart';

class Chat {
  final String id; // This should be the CONVERSATION UUID
  final String name;
  final String? subtitle;
  final String? avatarUrl;
  final Color? avatarColor;
  final List<String> participants;
  final Message? lastMessage;
  final DateTime? lastActive;
  final ChatType type;
  final bool isPinned;
  final int unreadCount;
  final bool isGroup;
  final String? groupCode;
  final String? description;
  final MessageStatus? lastMessageStatus;

  Chat({
    required this.id,
    required this.name,
    this.subtitle,
    this.avatarUrl,
    this.avatarColor,
    required this.participants,
    this.lastMessage,
    this.lastActive,
    required this.type,
    this.isPinned = false,
    this.unreadCount = 0,
    this.isGroup = false,
    this.groupCode,
    this.description,
    this.lastMessageStatus,
  });

  // Factory constructor to create Chat from JSON
  factory Chat.fromJson(Map<String, dynamic> json) {
    print('\n💬 Creating Chat from JSON:');
    print('📋 JSON keys: ${json.keys}');

    // Extract conversation ID
    String conversationId = _extractConversationId(json);

    // Get chat name
    String chatName = _extractChatName(json);

    // Get last message
    Message? lastMessage = _extractLastMessage(json);

    // Get participants
    List<String> participants = _extractParticipants(json);

    // Get last active time
    DateTime? lastActive = _extractLastActive(json, lastMessage);

    // Get unread count
    int unreadCount = _extractUnreadCount(json);

    // Determine chat type
    ChatType chatType = _determineChatType(json);

    // Check if it's a group
    bool isGroup = chatType == ChatType.group || chatType == ChatType.course;

    // Get group code
    String? groupCode = _extractGroupCode(json);

    // Get description
    String? description = _extractDescription(json);

    return Chat(
      id: conversationId,
      name: chatName,
      participants: participants,
      lastMessage: lastMessage,
      lastActive: lastActive,
      type: chatType,
      unreadCount: unreadCount,
      isGroup: isGroup,
      groupCode: groupCode,
      description: description,
    );
  }

  // Helper method to extract conversation ID
  static String _extractConversationId(Map<String, dynamic> json) {
    String? conversationId;

    // Try from id field
    if (json['id'] != null) {
      conversationId = json['id'].toString();
      print('✅ Got ID from json["id"]: $conversationId');
    }

    // Try from conversation_info
    if (json['conversation_info'] != null && json['conversation_info'] is Map) {
      final info = json['conversation_info'] as Map<String, dynamic>;
      if (info['conversation_id'] != null) {
        conversationId = info['conversation_id'].toString();
        print('✅ Got ID from conversation_info: $conversationId');
      }
    }

    return conversationId ?? 'temp_${DateTime.now().millisecondsSinceEpoch}';
  }

  // Helper method to extract chat name
  static String _extractChatName(Map<String, dynamic> json) {
    // For groups, use the group name from conversation_info
    if (json['conversation_info'] != null && json['conversation_info'] is Map) {
      final info = json['conversation_info'] as Map<String, dynamic>;

      // For groups
      if (info['name'] != null && info['name'].toString().trim().isNotEmpty) {
        final groupName = info['name'].toString().trim();

        // Add creator name if available
        if (info['creator'] != null && info['creator'] is Map) {
          final creator = info['creator'] as Map<String, dynamic>;
          final creatorName =
              creator['full_name'] ?? creator['username'] ?? 'Unknown';
          return '$groupName (by $creatorName)';
        }

        return groupName;
      }

      // For private chats with other_user
      if (info['other_user'] != null && info['other_user'] is Map) {
        final otherUser = info['other_user'] as Map<String, dynamic>;

        // Get user type
        final userType = otherUser['user_type']?.toString() ?? 'student';

        // Try full_name
        if (otherUser['full_name'] != null &&
            otherUser['full_name'].toString().trim().isNotEmpty) {
          final name = otherUser['full_name'].toString().trim();

          // Add identifier if available
          String identifier = '';
          if (userType == 'student' && otherUser['matric'] != null) {
            identifier = ' (${otherUser['matric']})';
          } else if (userType == 'dean' && otherUser['dean_id'] != null) {
            identifier = ' (${otherUser['dean_id']})';
          } else if ((userType == 'teacher' || userType == 'staff') &&
              otherUser['staff_id'] != null) {
            identifier = ' (${otherUser['staff_id']})';
          }

          return name + identifier;
        }

        // Try first_name + last_name
        final firstName = otherUser['first_name']?.toString() ?? '';
        final lastName = otherUser['last_name']?.toString() ?? '';
        if (firstName.isNotEmpty || lastName.isNotEmpty) {
          final name = '$firstName $lastName'.trim();

          // Add identifier if available
          String identifier = '';
          if (userType == 'student' && otherUser['matric'] != null) {
            identifier = ' (${otherUser['matric']})';
          } else if (userType == 'dean' && otherUser['dean_id'] != null) {
            identifier = ' (${otherUser['dean_id']})';
          } else if ((userType == 'teacher' || userType == 'staff') &&
              otherUser['staff_id'] != null) {
            identifier = ' (${otherUser['staff_id']})';
          }

          return name + identifier;
        }

        // Try username
        if (otherUser['username'] != null &&
            otherUser['username'].toString().trim().isNotEmpty) {
          return otherUser['username'].toString().trim();
        }
      }
    }

    // Fallback
    final type = _determineChatType(json);
    switch (type) {
      case ChatType.private:
        return 'Private Chat';
      case ChatType.group:
        return 'Group Chat';
      case ChatType.course:
        return 'Course Chat';
      // ignore: unreachable_switch_default
      default:
        return 'Chat';
    }
  }

  // Helper method to extract last message
  static Message? _extractLastMessage(Map<String, dynamic> json) {
    try {
      if (json['last_message'] != null) {
        // Check if it's a Map
        if (json['last_message'] is Map) {
          final lastMsgJson = json['last_message'] as Map<String, dynamic>;

          // Check if it has content or text
          if (lastMsgJson['content'] != null || lastMsgJson['text'] != null) {
            return Message.fromJson(lastMsgJson);
          }
        }
      }

      // Also check for last_message_text field
      if (json['last_message_text'] != null) {
        return Message(
          id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
          senderId: '0',
          text: json['last_message_text'].toString(),
          timestamp: DateTime.now(),
          isRead: false,
          isMe: false,
          status: MessageStatus.sent,
        );
      }
    } catch (e) {
      print('❌ Error extracting last message: $e');
    }

    return null;
  }

  // Helper method to extract participants
  static List<String> _extractParticipants(Map<String, dynamic> json) {
    final List<String> participants = [];

    // From participants array
    if (json['participants'] is List) {
      for (var p in json['participants'] as List) {
        if (p is Map) {
          // Check for user object
          if (p['user'] != null && p['user'] is Map) {
            final user = p['user'] as Map<String, dynamic>;
            if (user['id'] != null) {
              participants.add(user['id'].toString());
            }
          }
          // Check for direct user_id
          else if (p['user_id'] != null) {
            participants.add(p['user_id'].toString());
          }
        } else if (p is String) {
          participants.add(p);
        }
      }
    }

    return participants;
  }

  // Helper method to extract last active time
  static DateTime? _extractLastActive(
      Map<String, dynamic> json, Message? lastMessage) {
    try {
      // Priority 1: Use last message timestamp
      if (lastMessage != null) {
        return lastMessage.timestamp;
      }

      // Priority 2: Use last_active field
      if (json['last_active'] != null) {
        final lastActiveStr = json['last_active'].toString();
        final parsed = DateTime.tryParse(lastActiveStr);
        if (parsed != null) return parsed.toLocal();
      }

      // Priority 3: Use updated_at field
      if (json['updated_at'] != null) {
        final updatedAtStr = json['updated_at'].toString();
        final parsed = DateTime.tryParse(updatedAtStr);
        if (parsed != null) return parsed.toLocal();
      }

      // Priority 4: Use created_at field
      if (json['created_at'] != null) {
        final createdAtStr = json['created_at'].toString();
        final parsed = DateTime.tryParse(createdAtStr);
        if (parsed != null) return parsed.toLocal();
      }

      return DateTime.now().subtract(const Duration(days: 1));
    } catch (e) {
      print('❌ Error extracting last active: $e');
      return DateTime.now().subtract(const Duration(days: 1));
    }
  }

  // Helper method to extract unread count
  static int _extractUnreadCount(Map<String, dynamic> json) {
    try {
      if (json['unread_count'] != null) {
        if (json['unread_count'] is int) {
          return json['unread_count'] as int;
        }
        if (json['unread_count'] is String) {
          return int.tryParse(json['unread_count'] as String) ?? 0;
        }
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  // Helper method to determine chat type
  static ChatType _determineChatType(Map<String, dynamic> json) {
    final type = json['conversation_type']?.toString().toLowerCase();

    if (type == 'group') return ChatType.group;
    if (type == 'course') return ChatType.course;

    // Also check conversation_info for type
    if (json['conversation_info'] != null && json['conversation_info'] is Map) {
      final info = json['conversation_info'] as Map<String, dynamic>;
      if (info['code'] != null || info['members_count'] != null) {
        return ChatType.group;
      }
    }

    return ChatType.private;
  }

  // Helper method to extract group code
  static String? _extractGroupCode(Map<String, dynamic> json) {
    if (json['conversation_info'] != null && json['conversation_info'] is Map) {
      final info = json['conversation_info'] as Map<String, dynamic>;
      return info['code']?.toString();
    }
    return null;
  }

  // Helper method to extract description
  static String? _extractDescription(Map<String, dynamic> json) {
    if (json['conversation_info'] != null && json['conversation_info'] is Map) {
      final info = json['conversation_info'] as Map<String, dynamic>;
      return info['description']?.toString();
    }
    return null;
  }

  // copyWith method for creating updated Chat objects
  Chat copyWith({
    String? id,
    String? name,
    String? subtitle,
    String? avatarUrl,
    Color? avatarColor,
    List<String>? participants,
    Message? lastMessage,
    DateTime? lastActive,
    ChatType? type,
    bool? isPinned,
    int? unreadCount,
    bool? isGroup,
    String? groupCode,
    String? description,
    MessageStatus? lastMessageStatus,
  }) {
    return Chat(
      id: id ?? this.id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      avatarColor: avatarColor ?? this.avatarColor,
      participants: participants ?? this.participants,
      lastMessage: lastMessage ?? this.lastMessage,
      lastActive: lastActive ?? this.lastActive,
      type: type ?? this.type,
      isPinned: isPinned ?? this.isPinned,
      unreadCount: unreadCount ?? this.unreadCount,
      isGroup: isGroup ?? this.isGroup,
      groupCode: groupCode ?? this.groupCode,
      description: description ?? this.description,
      lastMessageStatus: lastMessageStatus ?? this.lastMessageStatus,
    );
  }

  // Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'subtitle': subtitle,
      'avatar_url': avatarUrl,
      'participants': participants,
      'last_message': lastMessage?.toJson(),
      'last_active': lastActive?.toIso8601String(),
      'type': type.toString().split('.').last,
      'is_pinned': isPinned,
      'unread_count': unreadCount,
      'is_group': isGroup,
      'group_code': groupCode,
      'description': description,
    };
  }

  // WhatsApp-style time formatting
  String get formattedLastActive {
    if (lastActive == null) return '';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final messageDate =
        DateTime(lastActive!.year, lastActive!.month, lastActive!.day);

    if (messageDate == today) {
      // Today: show time like "2:30 PM"
      final hour = lastActive!.hour;
      final minute = lastActive!.minute;
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
    } else if (messageDate == yesterday) {
      return 'Yesterday';
    } else if (now.difference(lastActive!).inDays < 7) {
      // Within a week: show weekday
      switch (lastActive!.weekday) {
        case 1:
          return 'Monday';
        case 2:
          return 'Tuesday';
        case 3:
          return 'Wednesday';
        case 4:
          return 'Thursday';
        case 5:
          return 'Friday';
        case 6:
          return 'Saturday';
        case 7:
          return 'Sunday';
        default:
          return '';
      }
    } else {
      // Older: show date like "Jan 15"
      final month = lastActive!.month;
      String monthStr;
      switch (month) {
        case 1:
          monthStr = 'Jan';
          break;
        case 2:
          monthStr = 'Feb';
          break;
        case 3:
          monthStr = 'Mar';
          break;
        case 4:
          monthStr = 'Apr';
          break;
        case 5:
          monthStr = 'May';
          break;
        case 6:
          monthStr = 'Jun';
          break;
        case 7:
          monthStr = 'Jul';
          break;
        case 8:
          monthStr = 'Aug';
          break;
        case 9:
          monthStr = 'Sep';
          break;
        case 10:
          monthStr = 'Oct';
          break;
        case 11:
          monthStr = 'Nov';
          break;
        case 12:
          monthStr = 'Dec';
          break;
        default:
          monthStr = '';
      }
      return '$monthStr ${lastActive!.day}';
    }
  }

  // Relative time (e.g., "2m ago", "1h ago", "Yesterday")
  String get relativeTime {
    if (lastActive == null) return '';

    final now = DateTime.now();
    final difference = now.difference(lastActive!);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return formattedLastActive;
    }
  }

  // Check if chat has unread messages
  bool get hasUnread => unreadCount > 0;

  // Last message preview with "You: " prefix for your messages
  String get lastMessagePreview {
    if (lastMessage == null || lastMessage!.text.isEmpty) {
      return 'No messages yet';
    }

    final text = lastMessage!.text;

    // If it's your message, add "You: "
    if (lastMessage!.isMe) {
      final preview = text.length <= 28 ? text : '${text.substring(0, 28)}...';
      return 'You: $preview';
    }

    // For group chats, show sender name if available
    if (isGroup &&
        lastMessage!.senderName != null &&
        lastMessage!.senderName!.isNotEmpty) {
      final senderName = lastMessage!.senderName!.split(' ').first;
      final preview = text.length <= 25 ? text : '${text.substring(0, 25)}...';
      return '$senderName: $preview';
    }

    // Regular preview
    if (text.length <= 30) return text;
    return '${text.substring(0, 30)}...';
  }

  // Check if user is online (for private chats)
  bool get isOnline {
    if (type != ChatType.private) return false;
    if (lastActive == null) return false;

    // Consider online if last active was less than 5 minutes ago
    return DateTime.now().difference(lastActive!).inMinutes < 5;
  }

  @override
  String toString() {
    return 'Chat(id: $id, name: $name, type: $type, unread: $unreadCount, lastActive: $lastActive)';
  }
}

enum ChatType { private, group, course }
