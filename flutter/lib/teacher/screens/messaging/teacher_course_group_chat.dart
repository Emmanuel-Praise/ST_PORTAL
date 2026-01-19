import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';
import 'models/teacher_message.dart';
import 'models/teacher_chat.dart';
import 'teacher_course_group_admin.dart';

class TeacherCourseGroupChat extends StatefulWidget {
  final TeacherChat chat;
  final bool isAdmin;

  const TeacherCourseGroupChat({
    super.key,
    required this.chat,
    this.isAdmin = true,
  });

  @override
  State<TeacherCourseGroupChat> createState() => _TeacherCourseGroupChatState();
}

class _TeacherCourseGroupChatState extends State<TeacherCourseGroupChat> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // For expandable pinned announcements
  final Map<String, bool> _expandedPinnedMessages = {};

  // Dummy messages
  final List<TeacherMessage> _messages = [
    TeacherMessage(
      id: '1',
      senderId: 'teacher1',
      senderName: 'Dr. Elizabeth Parker',
      content: 'Welcome to the CS101 course chat! Please introduce yourselves.',
      timestamp: DateTime.now().subtract(const Duration(days: 5)),
      isAnnouncement: true,
    ),
    TeacherMessage(
      id: '2',
      senderId: 'student1',
      senderName: 'Sarah Johnson',
      content: 'Hi everyone! I\'m Sarah, excited for this course!',
      timestamp: DateTime.now().subtract(const Duration(days: 5, hours: 1)),
    ),
    TeacherMessage(
      id: '3',
      senderId: 'student2',
      senderName: 'Michael Chen',
      content: 'Hello! Looking forward to learning programming basics.',
      timestamp: DateTime.now().subtract(const Duration(days: 5, hours: 2)),
    ),
    TeacherMessage(
      id: '4',
      senderId: 'teacher1',
      senderName: 'Dr. Elizabeth Parker',
      content: 'Assignment 1 has been posted on the portal. Due next Friday.',
      timestamp: DateTime.now().subtract(const Duration(days: 3)),
      isAnnouncement: true,
    ),
    TeacherMessage(
      id: '5',
      senderId: 'student3',
      senderName: 'Emma Wilson',
      content: 'Can someone explain the loop exercise from last class?',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
    ),
    TeacherMessage(
      id: '6',
      senderId: 'student4',
      senderName: 'David Brown',
      content: 'I can help! Let me share my notes.',
      timestamp: DateTime.now().subtract(const Duration(hours: 12)),
    ),
    TeacherMessage(
      id: '7',
      senderId: 'teacher1',
      senderName: 'Dr. Elizabeth Parker',
      content:
          'Office hours tomorrow from 2-4 PM. Join the office hours room! Bring your questions about the assignment. We will go through difficult concepts.',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      isAnnouncement: true,
      isPinned: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    // Initialize all pinned messages as collapsed
    for (var message in _messages.where((m) => m.isPinned)) {
      _expandedPinnedMessages[message.id] = false;
    }
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    final newMessage = TeacherMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      senderId: 'teacher1',
      senderName: 'Dr. Elizabeth Parker',
      content: _messageController.text.trim(),
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.add(newMessage);
    });

    _messageController.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  void _sendAnnouncement() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send Announcement'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Type your announcement...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              controller: TextEditingController(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Checkbox(value: true, onChanged: (val) {}),
                const SizedBox(width: 8),
                const Text('Pin announcement'),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Send announcement
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  void _showMessageOptions(TeacherMessage message) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),

              if (widget.isAdmin) ...[
                ListTile(
                  leading: const Icon(Icons.push_pin, color: Colors.orange),
                  title: const Text('Pin Message'),
                  onTap: () {
                    Navigator.pop(context);
                    // Pin message
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: const Text('Delete Message'),
                  onTap: () {
                    Navigator.pop(context);
                    _showDeleteConfirmation(message);
                  },
                ),
                const Divider(),
              ],

              ListTile(
                leading: const Icon(Icons.copy),
                title: const Text('Copy Text'),
                onTap: () {
                  Navigator.pop(context);
                  // Copy to clipboard
                },
              ),
              ListTile(
                leading: const Icon(Icons.reply),
                title: const Text('Reply'),
                onTap: () {
                  Navigator.pop(context);
                  // Reply to message
                },
              ),
              if (widget.isAdmin && !message.isAnnouncement)
                ListTile(
                  leading: const Icon(Icons.announcement, color: Colors.orange),
                  title: const Text('Mark as Announcement'),
                  onTap: () {
                    Navigator.pop(context);
                    // Convert to announcement
                  },
                ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  void _showDeleteConfirmation(TeacherMessage message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Message?'),
        content: const Text(
          'This action cannot be undone. All students will see that the message was deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _messages.removeWhere((m) => m.id == message.id);
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(TeacherMessage message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTeacher = message.senderId == 'teacher1';
    final isAnnouncement = message.isAnnouncement;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Column(
        crossAxisAlignment: isTeacher
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (isAnnouncement)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.announcement,
                        size: 18,
                        color: Colors.orange[700],
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'ANNOUNCEMENT',
                        style: TextStyle(
                          color: Colors.orange[700],
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                      const Spacer(),
                      if (message.isPinned)
                        Icon(
                          Icons.push_pin,
                          size: 14,
                          color: Colors.orange[700],
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message.content,
                    style: TextStyle(
                      color: isDark ? Colors.orange[100] : Colors.orange[900],
                      fontSize: 15,
                    ),
                    maxLines: null, // Allow multiple lines
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: Colors.orange.withOpacity(0.2),
                        child: Icon(
                          Icons.person,
                          size: 12,
                          color: Colors.orange[700],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        message.senderName,
                        style: TextStyle(
                          color: Colors.orange[700],
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _formatMessageTime(message.timestamp),
                        style: TextStyle(
                          color: Colors.orange[700],
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            GestureDetector(
              onLongPress: () => _showMessageOptions(message),
              child: Row(
                mainAxisAlignment: isTeacher
                    ? MainAxisAlignment.end
                    : MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Avatar for student messages (left side)
                  if (!isTeacher)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.grey.withOpacity(0.3),
                        child: Icon(
                          Icons.person,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),

                  // Message bubble
                  Flexible(
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.75,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isTeacher
                            ? AppColors.primaryBlue
                            : (isDark
                                  ? AppColors.darkSurface
                                  : Colors.grey[100]),
                        borderRadius: BorderRadius.circular(20),
                        border: !isTeacher
                            ? Border.all(color: Colors.grey.withOpacity(0.2))
                            : null,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Sender name (only for students)
                          if (!isTeacher)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                message.senderName,
                                style: TextStyle(
                                  color: AppColors.primaryBlue,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),

                          // Message content
                          Text(
                            message.content,
                            style: TextStyle(
                              color: isTeacher
                                  ? Colors.white
                                  : (isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.lightTextPrimary),
                              fontSize: 15,
                            ),
                            maxLines: null, // Allow multiple lines
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Avatar for teacher messages (right side)
                  if (isTeacher)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.primaryBlue.withOpacity(0.3),
                        child: Icon(
                          Icons.person,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // Time stamp
          Padding(
            padding: EdgeInsets.only(
              top: 4,
              left: isTeacher ? 0 : 48, // 48 = 32 (avatar) + 16 (padding)
              right: isTeacher ? 48 : 0,
            ),
            child: Text(
              _formatMessageTime(message.timestamp),
              style: TextStyle(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPinnedAnnouncements() {
    final pinnedMessages = _messages.where((m) => m.isPinned).toList();
    if (pinnedMessages.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(Icons.push_pin, size: 16, color: Colors.orange[700]),
                const SizedBox(width: 8),
                Text(
                  'PINNED ANNOUNCEMENTS',
                  style: TextStyle(
                    color: Colors.orange[700],
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  '${pinnedMessages.length}',
                  style: TextStyle(
                    color: Colors.orange[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          // Pinned messages (expandable)
          ...pinnedMessages.map((message) {
            final isExpanded = _expandedPinnedMessages[message.id] ?? false;
            final previewText = message.content.length > 50
                ? '${message.content.substring(0, 50)}...'
                : message.content;

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.03),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withOpacity(0.1)),
              ),
              child: Column(
                children: [
                  // Collapsed view
                  ListTile(
                    leading: Icon(
                      Icons.announcement,
                      size: 20,
                      color: Colors.orange[600],
                    ),
                    title: Text(
                      isExpanded ? message.content : previewText,
                      style: TextStyle(
                        color: Colors.orange[800],
                        fontSize: 13,
                        overflow: isExpanded
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                      ),
                      maxLines: isExpanded ? null : 2,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.isAdmin)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            color: Colors.red[400],
                            onPressed: () {
                              _unpinMessage(message);
                            },
                          ),
                        IconButton(
                          icon: Icon(
                            isExpanded ? Icons.expand_less : Icons.expand_more,
                            size: 20,
                          ),
                          color: Colors.orange[600],
                          onPressed: () {
                            setState(() {
                              _expandedPinnedMessages[message.id] = !isExpanded;
                            });
                          },
                        ),
                      ],
                    ),
                    onTap: () {
                      setState(() {
                        _expandedPinnedMessages[message.id] = !isExpanded;
                      });
                    },
                  ),

                  // Expanded info (if expanded)
                  if (isExpanded)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 10,
                                backgroundColor: Colors.orange.withOpacity(0.2),
                                child: Icon(
                                  Icons.person,
                                  size: 10,
                                  color: Colors.orange[700],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  message.senderName,
                                  style: TextStyle(
                                    color: Colors.orange[700],
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                _formatMessageTime(message.timestamp),
                                style: TextStyle(
                                  color: Colors.orange[600],
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  void _unpinMessage(TeacherMessage message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unpin Announcement?'),
        content: const Text(
          'This announcement will no longer be pinned at the top of the chat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                // In real app, update message in backend
                _expandedPinnedMessages.remove(message.id);
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Unpin'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.chat.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Text(
              '${widget.chat.memberCount} members • ${widget.chat.courseCode ?? "Course"}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (widget.isAdmin)
            IconButton(
              icon: const Icon(Icons.announcement_outlined),
              onPressed: _sendAnnouncement,
              tooltip: 'Send Announcement',
            ),
          if (widget.isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        TeacherCourseGroupAdmin(chat: widget.chat),
                  ),
                );
              },
              tooltip: 'Group Settings',
            ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                builder: (context) => _buildMoreOptions(),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Pinned Announcements Section
          _buildPinnedAnnouncements(),

          // Messages List
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.only(top: 8),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                return _buildMessageBubble(_messages[index]);
              },
            ),
          ),

          // Message Input
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              border: Border(
                top: BorderSide(
                  color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkBackground
                          : Colors.grey[100],
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.add, color: AppColors.primaryBlue),
                          onPressed: () {
                            // Add attachment
                          },
                        ),
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            decoration: const InputDecoration(
                              hintText: 'Type a message...',
                              border: InputBorder.none,
                            ),
                            maxLines: null, // Allow multiple lines
                            minLines: 1,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.emoji_emotions_outlined,
                            color: AppColors.primaryBlue,
                          ),
                          onPressed: () {
                            // Emoji picker
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoreOptions() {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 16),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          if (widget.isAdmin) ...[
            ListTile(
              leading: const Icon(Icons.edit, color: AppColors.primaryBlue),
              title: const Text('Edit Group Info'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        TeacherCourseGroupAdmin(chat: widget.chat),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.person_add,
                color: AppColors.primaryBlue,
              ),
              title: const Text('Add Members'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        TeacherCourseGroupAdmin(chat: widget.chat),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.group_remove, color: Colors.red),
              title: const Text('Remove Members'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        TeacherCourseGroupAdmin(chat: widget.chat),
                  ),
                );
              },
            ),
          ],

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  String _formatMessageTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inDays == 0) {
      return 'Today at ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday at ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays < 7) {
      final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return '${days[time.weekday - 1]} at ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else {
      return '${time.day}/${time.month}/${time.year.toString().substring(2)}';
    }
  }
}
