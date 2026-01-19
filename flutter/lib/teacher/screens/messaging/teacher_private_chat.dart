import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';
import 'models/teacher_message.dart';
import 'models/teacher_chat.dart';

class TeacherPrivateChat extends StatefulWidget {
  final TeacherChat chat;

  const TeacherPrivateChat({
    super.key,
    required this.chat,
  });

  @override
  State<TeacherPrivateChat> createState() => _TeacherPrivateChatState();
}

class _TeacherPrivateChatState extends State<TeacherPrivateChat> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  // Dummy messages for private chat
  final List<TeacherMessage> _messages = [
    TeacherMessage(
      id: '1',
      senderId: 'student1',
      senderName: 'Sarah Johnson',
      content: 'Hello Professor, I have a question about Assignment 2.',
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
    ),
    TeacherMessage(
      id: '2',
      senderId: 'teacher1',
      senderName: 'Dr. Elizabeth Parker',
      content: 'Sure Sarah, what would you like to know?',
      timestamp: DateTime.now().subtract(const Duration(days: 2, hours: 1)),
    ),
    TeacherMessage(
      id: '3',
      senderId: 'student1',
      senderName: 'Sarah Johnson',
      content: 'I\'m having trouble with the sorting algorithm implementation.',
      timestamp: DateTime.now().subtract(const Duration(days: 2, hours: 2)),
    ),
    TeacherMessage(
      id: '4',
      senderId: 'teacher1',
      senderName: 'Dr. Elizabeth Parker',
      content: 'Let me schedule a quick meeting to walk you through it.',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
    ),
    TeacherMessage(
      id: '5',
      senderId: 'student1',
      senderName: 'Sarah Johnson',
      content: 'Thank you! That would be really helpful.',
      timestamp: DateTime.now().subtract(const Duration(hours: 12)),
    ),
    TeacherMessage(
      id: '6',
      senderId: 'teacher1',
      senderName: 'Dr. Elizabeth Parker',
      content: 'How about tomorrow at 2 PM? Join the office hours room.',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
    ),
  ];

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

  Widget _buildMessageBubble(TeacherMessage message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTeacher = message.senderId == 'teacher1';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      child: Row(
        mainAxisAlignment: isTeacher ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isTeacher)
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.grey.withOpacity(0.3),
              child: Icon(
                Icons.person,
                size: 16,
                color: Colors.grey[600],
              ),
            ),
          if (!isTeacher) const SizedBox(width: 8),
          
          Flexible(
            child: Column(
              crossAxisAlignment: isTeacher ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!isTeacher)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 4),
                    child: Text(
                      message.senderName,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.7,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isTeacher
                        ? AppColors.primaryBlue
                        : (isDark
                            ? AppColors.darkSurface
                            : Colors.grey[100]),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    message.content,
                    style: TextStyle(
                      color: isTeacher
                          ? Colors.white
                          : (isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary),
                      fontSize: 15,
                    ),
                  ),
                ),
                
                const SizedBox(height: 4),
                
                Padding(
                  padding: EdgeInsets.only(
                    left: isTeacher ? 0 : 8,
                    right: isTeacher ? 8 : 0,
                  ),
                  child: Text(
                    _formatMessageTime(message.timestamp),
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          if (isTeacher) const SizedBox(width: 8),
          if (isTeacher)
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primaryBlue.withOpacity(0.3),
              child: const Icon(
                Icons.person,
                size: 16,
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }

  void _showStudentInfo() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                // Student Info
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.person,
                          size: 40,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.chat.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'MAT1234',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 30),
                
                // Course Info
                const Text(
                  'ENROLLED COURSES',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 12),
                
                _buildCourseCard('Introduction to Programming', 'CS101'),
                _buildCourseCard('Data Structures', 'CS201'),
                _buildCourseCard('Calculus I', 'MATH101'),
                
                const SizedBox(height: 30),
                
                // Actions
                const Text(
                  'ACTIONS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 12),
                
                ListTile(
                  leading: const Icon(Icons.assignment, color: AppColors.primaryBlue),
                  title: const Text('View Assignments'),
                  onTap: () {
                    Navigator.pop(context);
                    // View assignments
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.assessment, color: AppColors.primaryBlue),
                  title: const Text('View Grades'),
                  onTap: () {
                    Navigator.pop(context);
                    // View grades
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.attach_email, color: AppColors.primaryBlue),
                  title: const Text('Send Email'),
                  onTap: () {
                    Navigator.pop(context);
                    // Send email
                  },
                ),
                
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCourseCard(String name, String code) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              code.substring(0, 2),
              style: TextStyle(
                color: Colors.green[700],
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(code),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          // Navigate to course
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.grey.withOpacity(0.3),
              child: const Icon(
                Icons.person,
                color: Colors.grey,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.chat.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Text(
                  'Online',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
          ],
        ),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.videocam_outlined),
            onPressed: () {
              // Start video call
            },
          ),
          IconButton(
            icon: const Icon(Icons.call_outlined),
            onPressed: () {
              // Start audio call
            },
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: _showStudentInfo,
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages List
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.only(top: 16),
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
                  color: isDark
                      ? Colors.grey[800]!
                      : Colors.grey[200]!,
                ),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    Icons.add_circle_outline,
                    color: AppColors.primaryBlue,
                  ),
                  onPressed: () {
                    // Add attachment
                  },
                ),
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
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            decoration: const InputDecoration(
                              hintText: 'Type a message...',
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            maxLines: 4,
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
                        IconButton(
                          icon: Icon(
                            Icons.attach_file,
                            color: AppColors.primaryBlue,
                          ),
                          onPressed: () {
                            // Attach file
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

  String _formatMessageTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);
    
    if (difference.inDays == 0) {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${time.day}/${time.month}';
    }
  }
}