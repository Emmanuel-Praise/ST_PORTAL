// lib/student/screens/messages/message_home.dart - UPDATED INITIALIZATION
import 'dart:async';
import 'dart:convert';

import 'package:catuc/base_url/base_url.dart';
import 'package:catuc/student/screens/messages/data/user_data.dart';
import 'package:catuc/student/screens/messages/group/create_group_screen.dart';
import 'package:catuc/student/screens/messages/group/group_info_screen.dart';
import 'package:catuc/student/screens/messages/profile/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:catuc/theme/app_colors.dart';
import './chat_screen.dart';
import './chat_search_screen.dart';
import 'package:catuc/services/messaging_service.dart';
import 'package:catuc/student/screens/messages/data/chat_data.dart';

class MessagesHome extends StatefulWidget {
  const MessagesHome({super.key});

  @override
  State<MessagesHome> createState() => _MessagesHomeState();
}

class _MessagesHomeState extends State<MessagesHome> {
  final MessagingService _messagingService = MessagingService();
  final List<Chat> _conversations = [];
  bool _isLoading = true;
  // ignore: unused_field
  bool _isRefreshing = false;
  String? _currentUserId;
  // ignore: unused_field
  String? _currentUserName;

  // Search
  final TextEditingController _searchController = TextEditingController();
  bool _showSearch = false;
  List<Chat> _filteredConversations = [];

  // Tabs
  int _selectedTab = 0; // 0: All, 1: Private, 2: Groups

  @override
  void initState() {
    super.initState();
    _initialize();
    _setupWebSocket();
    _setupRefreshTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Refresh when returning to this screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadConversations(silent: true);
      }
    });
  }

  void _setupWebSocket() {
    // Listen for new messages to update conversation list
    // This would require adding a WebSocket listener in MessagingService
    // For now, we'll refresh when returning from chat screen
  }

  void _setupRefreshTimer() {
    // Refresh conversations every 10 seconds to keep list updated
    Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted && !_isLoading) {
        _loadConversations(silent: true);
      }
    });
  }

  Future<void> _initialize() async {
    try {
      print('🔍 MessagesHome: Initializing...');

      // FIRST: Check if user is logged in using AuthService
      // Note: Don't use SharedPreferences directly - let MessagingService handle it

      // Initialize messaging service
      await _messagingService.initialize();

      // Load user ID from AuthService (not SharedPreferences)
      final prefs = await SharedPreferences.getInstance();
      _currentUserId = prefs.getString('user_id');
      _currentUserName = prefs.getString('first_name') ?? 'User';

      if (_currentUserId == null) {
        print('⚠️ No user ID in SharedPreferences, checking secure storage...');
        // Try to get from secure storage via MessagingService
        // The MessagingService will handle this internally
      }

      print('👤 MessagesHome: User ID from SharedPreferences: $_currentUserId');

      await _loadConversations();
    } catch (e) {
      print('❌ MessagesHome initialization error: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _testApiDirectly() async {
    print('🔍 Testing API directly...');

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        print('❌ No auth token in SharedPreferences');
        return;
      }

      print(
          '🔑 Token exists: ${token.length > 20 ? '${token.substring(0, 20)}...' : token}');

      final response = await http.get(
        Uri.parse('${BaseUrl.baseUrl}/api/messaging/conversations/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      print('📡 API Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final dynamic data = json.decode(response.body);
        print('📊 Response type: ${data.runtimeType}');

        if (data is Map) {
          print('📦 Response is a Map with keys: ${data.keys}');
          print('📦 Full response: $data');

          // Check what's in the map
          for (var key in data.keys) {
            print('  $key: ${data[key].runtimeType}');
            if (data[key] is List) {
              print('    List length: ${(data[key] as List).length}');
              if ((data[key] as List).isNotEmpty) {
                print('    First item: ${data[key][0]}');
              }
            }
          }
        } else if (data is List) {
          print('✅ API returned a List directly');
          print('📊 Total conversations: ${data.length}');

          if (data.isNotEmpty) {
            print('\n🔍 First conversation:');
            print(data[0]);

            // Try to create a Chat from this
            try {
              final chat = Chat.fromJson(data[0]);
              print('\n✅ Created Chat:');
              print('  Name: ${chat.name}');
              print('  ID: ${chat.id}');
              print('  Type: ${chat.type}');
            } catch (e) {
              print('\n❌ Error creating Chat: $e');
            }
          }
        }
      } else {
        print('❌ API error: ${response.statusCode}');
        print('❌ Response: ${response.body}');
      }
    } catch (e) {
      print('❌ API test error: $e');
    }
  }

  Future<void> _clearAndReload() async {
    setState(() {
      _conversations.clear();
      _filteredConversations.clear();
      _isLoading = true;
    });

    await _loadConversations();
  }

  Future<void> _loadConversations({bool silent = false}) async {
    try {
      if (!silent) {
        setState(() => _isLoading = true);
      } else {
        setState(() => _isRefreshing = true);
      }

      print('📥 Loading conversations...');

      final conversations = await _messagingService.getUserConversations();

      print('✅ Loaded ${conversations.length} conversations from API');

      // WhatsApp-style sorting: sort by most recent activity
      conversations.sort((a, b) {
        // Get the most recent timestamp for each conversation
        DateTime getMostRecentTime(Chat chat) {
          // Priority 1: Last message timestamp
          if (chat.lastMessage != null) {
            return chat.lastMessage!.timestamp;
          }
          // Priority 2: Last active timestamp
          if (chat.lastActive != null) {
            return chat.lastActive!;
          }
          // Priority 3: Created/updated timestamp
          return DateTime(1970);
        }

        final aTime = getMostRecentTime(a);
        final bTime = getMostRecentTime(b);

        // Newest first (descending)
        return bTime.compareTo(aTime);
      });

      setState(() {
        _conversations.clear();
        _conversations.addAll(conversations);
        _filterConversations();
        _isLoading = false;
        _isRefreshing = false;
      });

      print('📊 Sorted conversations:');
      for (int i = 0; i < conversations.length; i++) {
        final chat = conversations[i];
        final time =
            chat.lastMessage?.timestamp ?? chat.lastActive ?? DateTime(1970);
        print(
            '  ${i + 1}. ${chat.name}: ${time.toLocal()} (${chat.unreadCount} unread)');
      }
    } catch (e) {
      print('❌ Error loading conversations: $e');
      setState(() {
        _isLoading = false;
        _isRefreshing = false;
      });
    }
  }

  void _filterConversations() {
    final searchText = _searchController.text.toLowerCase();

    setState(() {
      _filteredConversations = _conversations.where((chat) {
        // Apply tab filter
        bool tabFilter = true;
        if (_selectedTab == 1) tabFilter = chat.type == ChatType.private;
        if (_selectedTab == 2) tabFilter = chat.type == ChatType.group;

        // Apply search filter
        bool searchFilter = searchText.isEmpty ||
            chat.name.toLowerCase().contains(searchText) ||
            (chat.lastMessage?.text.toLowerCase().contains(searchText) ??
                false);

        return tabFilter && searchFilter;
      }).toList();
    });
  }

  void _openChat(Chat chat) async {
    // Mark as read before opening
    await _messagingService.markAsRead(chat.id);

    // Update local unread count
    final index = _conversations.indexWhere((c) => c.id == chat.id);
    if (index != -1) {
      setState(() {
        // Reset unread count for this chat
        final oldChat = _conversations[index];
        _conversations[index] = Chat(
          id: oldChat.id,
          name: oldChat.name,
          subtitle: oldChat.subtitle,
          avatarUrl: oldChat.avatarUrl,
          avatarColor: oldChat.avatarColor,
          participants: oldChat.participants,
          lastMessage: oldChat.lastMessage,
          lastActive: oldChat.lastActive,
          type: oldChat.type,
          isPinned: oldChat.isPinned,
          unreadCount: 0, // Reset to 0
          isGroup: oldChat.isGroup,
          groupCode: oldChat.groupCode,
          description: oldChat.description,
        );
        _filterConversations();
      });
    }

    // Navigate to chat
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          chat: chat,
          isCourseChat: chat.type == ChatType.course,
        ),
      ),
    );

    // Refresh conversations when returning from chat screen
    if (mounted) {
      await _loadConversations(silent: true);
    }
  }

  void _openProfile(Chat chat) {
    if (chat.type == ChatType.private) {
      // Find the other user ID
      String? otherUserId;
      for (var participant in chat.participants) {
        if (participant != _currentUserId) {
          otherUserId = participant;
          break;
        }
      }

      if (otherUserId != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProfileScreen(userId: otherUserId!),
          ),
        );
      }
    } else {
      // For groups, show group info
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => GroupInfoScreen(
            chat: chat,
            isCourseGroup: chat.type == ChatType.course,
          ),
        ),
      );
    }
  }

  Widget _buildChatItem(Chat chat, BuildContext context, bool isDark) {
    final hasUnread = chat.unreadCount > 0;
    final isOnline = chat.lastActive != null &&
        DateTime.now().difference(chat.lastActive!).inMinutes < 5;

    return Dismissible(
      key: Key(chat.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white, size: 30),
      ),
      confirmDismiss: (direction) async {
        return await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Chat'),
            content:
                Text('Are you sure you want to delete chat with ${chat.name}?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) {
        setState(() {
          _conversations.removeWhere((c) => c.id == chat.id);
          _filterConversations();
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chat with ${chat.name} deleted'),
            backgroundColor: Colors.red,
          ),
        );
      },
      child: Material(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        child: InkWell(
          onTap: () => _openChat(chat),
          onLongPress: () => _showChatOptions(chat),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar with unread indicator - ORIGINAL CODE WITH SHAPE MODIFICATION
                Stack(
                  children: [
                    // ONLY CHANGE: Use Box for groups, Circle for private chats
                    chat.type == ChatType.group || chat.type == ChatType.course
                        ? Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                  12), // Square with rounded corners
                              color: chat.avatarColor ?? AppColors.primaryBlue,
                              image: chat.avatarUrl != null
                                  ? DecorationImage(
                                      image: NetworkImage(chat.avatarUrl!),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: chat.avatarUrl == null
                                ? Center(
                                    child: Icon(
                                      Icons.group,
                                      size: 24,
                                      color: Colors.white,
                                    ),
                                  )
                                : null,
                          )
                        : CircleAvatar(
                            radius: 28,
                            backgroundColor:
                                chat.avatarColor ?? AppColors.primaryBlue,
                            backgroundImage: chat.avatarUrl != null
                                ? NetworkImage(chat.avatarUrl!) as ImageProvider
                                : null,
                            child: chat.avatarUrl == null
                                ? Text(
                                    chat.name.substring(0, 1).toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  )
                                : null,
                          ),

                    // Online indicator (for private chats) - ORIGINAL
                    if (chat.type == ChatType.private && isOnline)
                      Positioned(
                        bottom: 2,
                        right: 2,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            border: Border.fromBorderSide(
                              BorderSide(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                      ),

                    // Group indicator - ORIGINAL
                    if (chat.type == ChatType.group ||
                        chat.type == ChatType.course)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color:
                                  isDark ? AppColors.darkSurface : Colors.white,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.group,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),

                    // Unread badge on avatar (small dot) - ORIGINAL
                    if (hasUnread)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                            border: Border.fromBorderSide(
                              BorderSide(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(width: 16),

                // Chat info - ORIGINAL
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              chat.name,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            _formatTime(chat.lastActive),
                            style: TextStyle(
                              fontSize: 12,
                              color:
                                  isDark ? Colors.grey[500] : Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              chat.lastMessagePreview,
                              style: TextStyle(
                                fontSize: 14,
                                color: hasUnread
                                    ? (isDark ? Colors.white : Colors.black)
                                    : (isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[700]),
                                fontWeight: hasUnread
                                    ? FontWeight.w500
                                    : FontWeight.normal,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),

                          // Unread count badge (like WhatsApp) - ORIGINAL
                          if (hasUnread && chat.unreadCount > 0)
                            Container(
                              width: 20,
                              height: 20,
                              margin: const EdgeInsets.only(left: 8),
                              decoration: const BoxDecoration(
                                color: AppColors.primaryBlue,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  chat.unreadCount > 9
                                      ? '9+'
                                      : chat.unreadCount.toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (chat.type == ChatType.group ||
                          chat.type == ChatType.course)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${chat.participants.length} members',
                            style: TextStyle(
                              fontSize: 12,
                              color:
                                  isDark ? Colors.grey[500] : Colors.grey[600],
                            ),
                          ),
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

// Helper function to format time like WhatsApp
  String _formatTime(DateTime? time) {
    if (time == null) return '';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final messageDate = DateTime(time.year, time.month, time.day);

    if (messageDate == today) {
      final hour = time.hour;
      final minute = time.minute;
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
    } else if (messageDate == yesterday) {
      return 'Yesterday';
    } else if (now.difference(time).inDays < 7) {
      return _getWeekday(time.weekday);
    } else {
      final month = _getMonthAbbreviation(time.month);
      return '$month ${time.day}';
    }
  }

  String _getWeekday(int weekday) {
    switch (weekday) {
      case 1:
        return 'Mon';
      case 2:
        return 'Tue';
      case 3:
        return 'Wed';
      case 4:
        return 'Thu';
      case 5:
        return 'Fri';
      case 6:
        return 'Sat';
      case 7:
        return 'Sun';
      default:
        return '';
    }
  }

  String _getMonthAbbreviation(int month) {
    switch (month) {
      case 1:
        return 'Jan';
      case 2:
        return 'Feb';
      case 3:
        return 'Mar';
      case 4:
        return 'Apr';
      case 5:
        return 'May';
      case 6:
        return 'Jun';
      case 7:
        return 'Jul';
      case 8:
        return 'Aug';
      case 9:
        return 'Sep';
      case 10:
        return 'Oct';
      case 11:
        return 'Nov';
      case 12:
        return 'Dec';
      default:
        return '';
    }
  }

// In message_home.dart - Update the helper method
  // ignore: unused_element
  Widget _buildChatMessageStatus(Message message) {
    // Use message.status instead of checking deliveredAt/isRead
    switch (message.status) {
      case MessageStatus.read:
        return const Icon(Icons.done_all, size: 16, color: Colors.blue);
      case MessageStatus.delivered:
        return const Icon(Icons.done_all, size: 16, color: Colors.grey);
      case MessageStatus.sent:
      // ignore: unreachable_switch_default
      default:
        return const Icon(Icons.done, size: 16, color: Colors.grey);
    }
  }

  void _showChatOptions(Chat chat) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.visibility_off, color: Colors.grey),
                title: const Text('Mark as read'),
                onTap: () {
                  Navigator.pop(context);
                  _messagingService.markAsRead(chat.id);
                  _loadConversations(silent: true);
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.notifications_off, color: Colors.grey),
                title: const Text('Mute notifications'),
                onTap: () {
                  Navigator.pop(context);
                  // TODO: Implement mute notifications
                },
              ),
              ListTile(
                leading: const Icon(Icons.archive, color: Colors.grey),
                title: const Text('Archive chat'),
                onTap: () {
                  Navigator.pop(context);
                  // TODO: Implement archive functionality
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  'Delete chat',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  // TODO: Implement delete functionality
                },
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline,
            size: 80,
            color: isDark ? Colors.grey[600] : Colors.grey[400],
          ),
          const SizedBox(height: 20),
          Text(
            'No conversations yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Start a conversation by tapping the + button below',
            style: TextStyle(
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _showCreateOptions,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Start New Chat',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String text, int index, bool isDark) {
    final isSelected = _selectedTab == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTab = index;
            _filterConversations();
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected ? AppColors.primaryBlue : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              color: isSelected
                  ? AppColors.primaryBlue
                  : (isDark ? Colors.grey[500] : Colors.grey[600]),
            ),
          ),
        ),
      ),
    );
  }

  void _showCreateOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading:
                    const Icon(Icons.person_add, color: AppColors.primaryBlue),
                title: const Text('New Private Chat'),
                onTap: () {
                  Navigator.pop(context);
                  _startNewPrivateChat();
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.group_add, color: AppColors.primaryBlue),
                title: const Text('Create Group'),
                onTap: () {
                  Navigator.pop(context);
                  _createNewGroup();
                },
              ),
              ListTile(
                leading: const Icon(Icons.group, color: AppColors.primaryBlue),
                title: const Text('Join Group'),
                onTap: () {
                  Navigator.pop(context);
                  _joinExistingGroup();
                },
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _startNewPrivateChat() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ChatSearchScreen(initialMode: 'private'),
      ),
    ).then((_) => _loadConversations());
  }

  void _createNewGroup() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateGroupScreen(),
      ),
    ).then((newGroup) {
      if (newGroup != null && newGroup is Chat) {
        // Add the new group to the conversations list
        setState(() {
          _conversations.insert(0, newGroup);
          _filterConversations();
        });

        // Optionally navigate to the new group chat
        _openChat(newGroup);
      }
    });
  }

  void _joinExistingGroup() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ChatSearchScreen(initialMode: 'join'),
      ),
    ).then((_) => _loadConversations());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor:
            isDark ? AppColors.darkSurface : AppColors.lightSurface,
        elevation: 1,
        title: _showSearch
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Search conversations...',
                  hintStyle: TextStyle(
                    color: isDark ? Colors.grey[500] : Colors.grey[600],
                  ),
                  border: InputBorder.none,
                ),
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                ),
                onChanged: (_) => _filterConversations(),
              )
            : const Text('Messages'),
        actions: [
          if (!_showSearch)
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () {
                setState(() => _showSearch = true);
              },
            ),
          if (_showSearch)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _showSearch = false;
                  _searchController.clear();
                  _filterConversations();
                });
              },
            ),
          // In the AppBar actions, add a debug button:
          if (!_showSearch)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (value) {
                if (value == 'debug') {
                  _testApiDirectly();
                } else if (value == 'clear') {
                  _clearAndReload();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'debug',
                  child: Text('Debug API'),
                ),
                const PopupMenuItem(
                  value: 'clear',
                  child: Text('Clear & Reload'),
                ),
              ],
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Container(
            color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            child: Row(
              children: [
                _buildTabButton('All', 0, isDark),
                _buildTabButton('Private', 1, isDark),
                _buildTabButton('Groups', 2, isDark),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _filteredConversations.isEmpty
              ? _buildEmptyState(isDark)
              : RefreshIndicator(
                  onRefresh: () => _loadConversations(),
                  child: ListView.separated(
                    itemCount: _filteredConversations.length,
                    separatorBuilder: (context, index) => Container(
                      height: 0,
                      color: isDark ? Colors.grey[800] : Colors.grey[200],
                    ),
                    itemBuilder: (context, index) {
                      return _buildChatItem(
                        _filteredConversations[index],
                        context,
                        isDark,
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateOptions,
        backgroundColor: AppColors.primaryBlue,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
