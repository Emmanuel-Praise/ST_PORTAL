import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';
import 'models/teacher_chat.dart';
import 'teacher_course_group_chat.dart';
import 'teacher_private_chat.dart';
import 'teacher_create_room.dart';
import 'teacher_broadcast_announcement.dart';

class TeacherMessagingHome extends StatefulWidget {
  const TeacherMessagingHome({super.key});

  @override
  State<TeacherMessagingHome> createState() => _TeacherMessagingHomeState();
}

class _TeacherMessagingHomeState extends State<TeacherMessagingHome>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedTab = 0;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _tabTitles = ['All', 'Course Groups', 'Private', 'Rooms'];

  // Dummy data for teacher chats
  final List<TeacherChat> _allChats = [
    // Course Groups (Teacher is admin)
    TeacherChat(
      id: '1',
      type: ChatType.course,
      name: 'Introduction to Programming',
      courseCode: 'CS101',
      courseId: 'cs101',
      lastMessage: 'Assignment 3 has been posted. Due date: Dec 20',
      lastMessageTime: DateTime.now().subtract(const Duration(hours: 2)),
      isPinned: true,
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
      isAdmin: true,
      memberCount: 45,
      groupIdCode: 'GRP-7823',
    ),
    TeacherChat(
      id: '2',
      type: ChatType.course,
      name: 'Data Structures',
      courseCode: 'CS201',
      courseId: 'cs201',
      lastMessage: 'Quiz next week on sorting algorithms',
      lastMessageTime: DateTime.now().subtract(const Duration(days: 1)),
      createdAt: DateTime.now().subtract(const Duration(days: 25)),
      isAdmin: true,
      memberCount: 38,
      groupIdCode: 'GRP-4591',
    ),
    // Private Chats
    TeacherChat(
      id: '3',
      type: ChatType.private,
      name: 'Sarah Johnson',
      lastMessage: 'Can I get an extension for Assignment 2?',
      lastMessageTime: DateTime.now().subtract(const Duration(minutes: 30)),
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
    ),
    TeacherChat(
      id: '4',
      type: ChatType.private,
      name: 'Michael Chen',
      lastMessage: 'Thanks for the clarification!',
      lastMessageTime: DateTime.now().subtract(const Duration(hours: 5)),
      createdAt: DateTime.now().subtract(const Duration(days: 10)),
    ),
    // Custom Groups (Teacher created)
    TeacherChat(
      id: '5',
      type: ChatType.group,
      name: 'CS101 TAs',
      lastMessage: 'Meeting tomorrow at 10 AM',
      lastMessageTime: DateTime.now().subtract(const Duration(days: 2)),
      isPinned: true,
      createdAt: DateTime.now().subtract(const Duration(days: 15)),
      isAdmin: true,
      memberCount: 4,
      groupIdCode: 'GRP-6154',
    ),
    // Rooms (Join by code)
    TeacherChat(
      id: '6',
      type: ChatType.room,
      name: 'Office Hours Room',
      lastMessage: 'Join for quick questions',
      lastMessageTime: DateTime.now().subtract(const Duration(days: 3)),
      createdAt: DateTime.now().subtract(const Duration(days: 20)),
      isAdmin: true,
      memberCount: 12,
      groupIdCode: 'ROOM-8921',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabTitles.length, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _selectedTab = _tabController.index;
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<TeacherChat> get _filteredChats {
    List<TeacherChat> filtered = [];

    // First filter by tab
    switch (_selectedTab) {
      case 0: // All
        filtered = _allChats;
        break;
      case 1: // Course Groups
        filtered = _allChats
            .where((chat) => chat.type == ChatType.course)
            .toList();
        break;
      case 2: // Private
        filtered = _allChats
            .where((chat) => chat.type == ChatType.private)
            .toList();
        break;
      case 3: // Rooms
        filtered = _allChats
            .where((chat) => chat.type == ChatType.room)
            .toList();
        break;
      default:
        filtered = _allChats;
    }

    // Then filter by search query
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((chat) {
        final name = chat.name.toLowerCase();
        final query = _searchQuery.toLowerCase();
        return name.contains(query);
      }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text(
          'Messages',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'broadcast') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TeacherBroadcastAnnouncement(),
                  ),
                );
              }
              // Handle other menu selections
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'create_group',
                child: Row(
                  children: [
                    Icon(Icons.group_add, size: 20),
                    SizedBox(width: 12),
                    Text('Create Group'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'create_room',
                child: Row(
                  children: [
                    Icon(Icons.meeting_room, size: 20),
                    SizedBox(width: 12),
                    Text('Create Room'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'broadcast',
                child: Row(
                  children: [
                    Icon(Icons.announcement, size: 20),
                    SizedBox(width: 12),
                    Text('Send Announcement'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: AppColors.primaryBlue,
            child: TabBar(
              controller: _tabController,
              tabs: _tabTitles.map((title) => Tab(text: title)).toList(),
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelStyle: const TextStyle(fontWeight: FontWeight.w600),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.normal,
              ),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white.withOpacity(0.7),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search chats...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: isDark ? AppColors.darkSurface : Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                            _searchController.clear();
                          });
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Chat List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await Future.delayed(const Duration(seconds: 1));
              },
              child: ListView.builder(
                padding: const EdgeInsets.only(top: 8),
                itemCount: _filteredChats.length,
                itemBuilder: (context, index) {
                  return _buildChatItem(_filteredChats[index]);
                },
              ),
            ),
          ),
        ],
      ),

      // Floating Action Button
      floatingActionButton: _selectedTab == 3
          ? FloatingActionButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TeacherCreateRoom(),
                  ),
                );
              },
              backgroundColor: Colors.purple,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add),
            )
          : _selectedTab == 2
          ? FloatingActionButton(
              onPressed: () {
                // Navigate to add student chat
              },
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              child: const Icon(Icons.person_add),
            )
          : null,
    );
  }

  Widget _buildChatItem(TeacherChat chat) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (chat.type == ChatType.course || chat.type == ChatType.group) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      TeacherCourseGroupChat(chat: chat, isAdmin: chat.isAdmin),
                ),
              );
            } else if (chat.type == ChatType.private) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TeacherPrivateChat(chat: chat),
                ),
              );
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Avatar
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _getAvatarColor(chat),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Center(
                    child: Icon(
                      _getChatIcon(chat),
                      size: 24,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Chat Info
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
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.lightTextPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (chat.lastMessageTime != null)
                            Text(
                              _formatTime(chat.lastMessageTime!),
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

                      // Last message
                      Text(
                        chat.lastMessage ?? _getChatSubtitle(chat),
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getAvatarColor(TeacherChat chat) {
    switch (chat.type) {
      case ChatType.course:
        return Colors.green[400]!;
      case ChatType.group:
        return Colors.blue[400]!;
      case ChatType.room:
        return Colors.purple[400]!;
      case ChatType.private:
        return Colors.grey[600]!;
    }
  }

  IconData _getChatIcon(TeacherChat chat) {
    switch (chat.type) {
      case ChatType.course:
        return Icons.school;
      case ChatType.group:
        return Icons.group;
      case ChatType.room:
        return Icons.meeting_room;
      case ChatType.private:
        return Icons.person;
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inDays == 0) {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return days[time.weekday - 1];
    } else {
      return '${time.day}/${time.month}';
    }
  }

  String _getChatSubtitle(TeacherChat chat) {
    switch (chat.type) {
      case ChatType.course:
        return 'Course group';
      case ChatType.group:
        return 'Group chat';
      case ChatType.room:
        return 'Room';
      case ChatType.private:
        return 'Private message';
    }
  }
}
