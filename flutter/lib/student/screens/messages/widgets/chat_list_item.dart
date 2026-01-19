// import 'package:catuc/screens/messages/data/user_data.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../theme/app_colors.dart';

// Local definitions to avoid dependency on chat_data.dart
enum LocalChatType { private, group, course }

class LocalChat {
  final String id;
  final String name;
  final String? subtitle;
  final String? avatarUrl;
  final Color? avatarColor;
  final List<String> participants;
  final DateTime? lastActive;
  final LocalChatType type;
  final bool isPinned;
  final int unreadCount;
  final bool isGroup;
  final String? lastMessageText;

  LocalChat({
    required this.id,
    required this.name,
    this.subtitle,
    this.avatarUrl,
    this.avatarColor,
    required this.participants,
    this.lastActive,
    required this.type,
    this.isPinned = false,
    this.unreadCount = 0,
    this.isGroup = false,
    this.lastMessageText,
  });
}

class ChatListItem extends StatelessWidget {
  final LocalChat chat;
  final VoidCallback onTap;
  
  const ChatListItem({
    super.key,
    required this.chat,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    String timeText = '';
    if (chat.lastActive != null) {
      final now = DateTime.now();
      final lastActive = chat.lastActive!;
      
      if (now.difference(lastActive).inDays == 0) {
        timeText = DateFormat('h:mm a').format(lastActive);
      } else if (now.difference(lastActive).inDays == 1) {
        timeText = 'Yesterday';
      } else if (now.difference(lastActive).inDays < 7) {
        timeText = DateFormat('EEE').format(lastActive);
      } else {
        timeText = DateFormat('MM/dd').format(lastActive);
      }
    }

    return InkWell(
      onTap: onTap,
      splashColor: AppColors.primaryBlue.withOpacity(0.1),
      highlightColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isDark
                  ? AppColors.darkSurface.withOpacity(0.5)
                  : Colors.grey.shade200,
              width: 0.5,
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar
            _buildAvatar(),
            const SizedBox(width: 12),
            
            // Chat info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          chat.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        timeText,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          chat.subtitle ?? chat.lastMessageText ?? '',
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (chat.unreadCount > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            chat.unreadCount > 99
                                ? '99+'
                                : chat.unreadCount.toString(),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  
                  // Course/Group tag
                  if (chat.type != LocalChatType.private) ...[
                    const SizedBox(height: 4),
                    Container(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.6,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _getTagColor(chat.type, isDark),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _getTagText(chat.type),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    return SizedBox(
      width: 50,
      child: Stack(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: chat.avatarColor ?? AppColors.primaryBlue.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: chat.avatarUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(25),
                    child: Image.network(
                      chat.avatarUrl!,
                      fit: BoxFit.cover,
                    ),
                  )
                : Center(
                    child: Text(
                      chat.name.substring(0, 1).toUpperCase(),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: chat.avatarColor?.withOpacity(0.8) ??
                            AppColors.primaryBlue,
                      ),
                    ),
                  ),
          ),
          if (!chat.isGroup && chat.type == LocalChatType.private)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: chat.lastActive != null &&
                          DateTime.now()
                                  .difference(chat.lastActive!)
                                  .inMinutes <
                              5
                      ? Colors.green
                      : Colors.grey,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _getTagColor(LocalChatType type, bool isDark) {
    switch (type) {
      case LocalChatType.course:
        return isDark
            ? AppColors.primaryBlue.withOpacity(0.3)
            : AppColors.primaryBlue.withOpacity(0.1);
      case LocalChatType.group:
        return isDark
            ? AppColors.primaryYellow.withOpacity(0.3)
            : AppColors.primaryYellow.withOpacity(0.1);
      default:
        return Colors.transparent;
    }
  }

  String _getTagText(LocalChatType type) {
    switch (type) {
      case LocalChatType.course:
        return 'Course';
      case LocalChatType.group:
        return 'Group';
      default:
        return '';
    }
  }
}