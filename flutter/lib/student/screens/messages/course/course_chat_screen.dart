// // lib/student/screens/messages/course/course_chat_screen.dart

// import 'package:catuc/student/screens/messages/data/user_data.dart';
// import 'package:flutter/material.dart';
// import 'package:catuc/theme/app_colors.dart';
// import 'package:catuc/student/screens/messages/data/chat_data.dart';
// import 'package:catuc/services/messaging_service.dart';
// import 'package:catuc/services/websocket_service.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:catuc/student/screens/messages/widgets/message_bubble.dart';
// import 'package:image_picker/image_picker.dart';
// import 'dart:io';
// import 'package:http/http.dart' as http;
// import 'dart:convert';
// import 'package:catuc/student/screens/messages/course/announcement_screen.dart';

// class CourseChatScreen extends StatefulWidget {
//   final Chat chat;
//   final dynamic courseGroup;

//   const CourseChatScreen({
//     super.key,
//     required this.chat,
//     required this.courseGroup,
//   });

//   @override
//   State<CourseChatScreen> createState() => _CourseChatScreenState();
// }

// class _CourseChatScreenState extends State<CourseChatScreen> {
//   final TextEditingController _messageController = TextEditingController();
//   final ScrollController _scrollController = ScrollController();
//   final MessagingService _messagingService = MessagingService();
//   final WebSocketService _webSocketService = WebSocketService();
//   final List<Message> _messages = [];
//   final List<dynamic> _announcements = [];

//   bool _isLoading = true;
//   bool _isSending = false;
//   String? _currentUserId;
//   bool _isTeacher = false;

//   final String _baseUrl = 'http://192.168.1.196:8080/api/messaging';

//   @override
//   void initState() {
//     super.initState();
//     _initialize();
//   }

//   Future<void> _initialize() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       _currentUserId = prefs.getString('user_id');

//       await _messagingService.initialize();
//       _checkIfTeacher();
//       await _loadMessages();
//       await _loadAnnouncements();
//       _setupWebSocket();
//     } catch (e) {
//       print('Error initializing course chat: $e');
//       setState(() => _isLoading = false);
//     }
//   }

//   Future<void> _checkIfTeacher() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final token = prefs.getString('auth_token');

//       final response = await http.get(
//         Uri.parse('$_baseUrl/course-groups/${widget.courseGroup['id']}/'),
//         headers: {
//           'Content-Type': 'application/json',
//           'Authorization': 'Token $token',
//         },
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         final teacherId = data['teacher']['id'];
//         setState(() {
//           _isTeacher = teacherId.toString() == _currentUserId;
//         });
//       }
//     } catch (e) {
//       print('Error checking teacher status: $e');
//     }
//   }

//   Future<void> _loadMessages() async {
//     try {
//       final messages = await _messagingService.getMessages(widget.chat.id);

//       setState(() {
//         _messages.clear();
//         _messages.addAll(messages.map((msg) => msg.copyWith(
//               isMe: msg.senderId == _currentUserId,
//             )));
//         _isLoading = false;
//       });

//       WidgetsBinding.instance.addPostFrameCallback((_) {
//         if (_scrollController.hasClients && mounted) {
//           _scrollController.animateTo(
//             _scrollController.position.maxScrollExtent,
//             duration: const Duration(milliseconds: 300),
//             curve: Curves.easeOut,
//           );
//         }
//       });
//     } catch (e) {
//       print('Error loading messages: $e');
//       setState(() => _isLoading = false);
//     }
//   }

//   Future<void> _loadAnnouncements() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final token = prefs.getString('auth_token');

//       final response = await http.get(
//         Uri.parse(
//             '$_baseUrl/course-groups/${widget.courseGroup['id']}/announcements/'),
//         headers: {
//           'Content-Type': 'application/json',
//           'Authorization': 'Token $token',
//         },
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         setState(() {
//           _announcements.clear();
//           _announcements.addAll(data['results'] ?? data);
//         });
//       }
//     } catch (e) {
//       print('Error loading announcements: $e');
//     }
//   }

//   void _setupWebSocket() {
//     _webSocketService.setOnMessageCallback(_handleNewMessage);
//     _webSocketService.connect();
//   }

//   void _handleNewMessage(Map<String, dynamic> messageData) {
//     if (messageData['type'] == 'new_message' && mounted) {
//       setState(() {
//         final isMyMessage =
//             (messageData['sender_id']?.toString() ?? '0') == _currentUserId;

//         final newMessage = Message(
//           id: messageData['id']?.toString() ?? '',
//           senderId: messageData['sender_id']?.toString() ?? '0',
//           text: messageData['content'] ?? messageData['text'] ?? '',
//           timestamp: DateTime.now(),
//           isRead: false,
//           isMe: isMyMessage,
//           status: isMyMessage ? MessageStatus.sent : MessageStatus.delivered,
//         );
//         _messages.add(newMessage);
//       });

//       WidgetsBinding.instance.addPostFrameCallback((_) {
//         if (_scrollController.hasClients && mounted) {
//           _scrollController.animateTo(
//             _scrollController.position.maxScrollExtent,
//             duration: const Duration(milliseconds: 300),
//             curve: Curves.easeOut,
//           );
//         }
//       });
//     }
//   }

//   Future<void> _sendMessage() async {
//     final text = _messageController.text.trim();
//     if (text.isEmpty || _isSending) return;

//     setState(() => _isSending = true);

//     final tempMessage = Message(
//       id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
//       senderId: _currentUserId ?? '0',
//       text: text,
//       timestamp: DateTime.now(),
//       isRead: false,
//       isMe: true,
//       status: MessageStatus.sent,
//     );

//     setState(() {
//       _messages.add(tempMessage);
//       _messageController.clear();
//     });

//     try {
//       await _messagingService.sendMessage(
//         conversationId: widget.chat.id,
//         content: text,
//       );

//       if (_webSocketService.isConnected) {
//         _webSocketService.sendMessage(
//           conversationId: widget.chat.id,
//           content: text,
//         );
//       }
//     } catch (e) {
//       print('Error sending message: $e');
//     } finally {
//       setState(() => _isSending = false);
//     }
//   }

//   Widget _buildAnnouncementBanner(
//       dynamic announcement, BuildContext context, bool isDark) {
//     final type = announcement['announcement_type'] ?? 'general';
//     final isPinned = announcement['is_pinned'] ?? false;
//     final isImportant = announcement['is_important'] ?? false;

//     // Colors based on announcement type
//     Color backgroundColor;
//     Color textColor;

//     switch (type) {
//       case 'important':
//         backgroundColor = Colors.red.withOpacity(0.1);
//         textColor = Colors.red;
//         break;
//       case 'exam':
//         backgroundColor = Colors.orange.withOpacity(0.1);
//         textColor = Colors.orange;
//         break;
//       case 'assignment':
//         backgroundColor = Colors.blue.withOpacity(0.1);
//         textColor = Colors.blue;
//         break;
//       default:
//         backgroundColor = Colors.green.withOpacity(0.1);
//         textColor = Colors.green;
//     }

//     if (isImportant) {
//       backgroundColor = Colors.red.withOpacity(0.2);
//       textColor = Colors.red;
//     }

//     return Container(
//       margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//       decoration: BoxDecoration(
//         color: backgroundColor,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: textColor.withOpacity(0.3)),
//       ),
//       child: InkWell(
//         borderRadius: BorderRadius.circular(12),
//         onTap: () {
//           Navigator.push(
//             context,
//             MaterialPageRoute(
//               builder: (context) => AnnouncementScreen(
//                 announcement: announcement,
//                 courseGroup: widget.courseGroup,
//                 isTeacher: _isTeacher,
//               ),
//             ),
//           );
//         },
//         child: Padding(
//           padding: const EdgeInsets.all(12),
//           child: Row(
//             children: [
//               Icon(
//                 isPinned ? Icons.push_pin : Icons.announcement,
//                 color: textColor,
//                 size: 20,
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Row(
//                       children: [
//                         Expanded(
//                           child: Text(
//                             announcement['title'] ?? 'Announcement',
//                             style: TextStyle(
//                               fontWeight: FontWeight.bold,
//                               color: textColor,
//                             ),
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis,
//                           ),
//                         ),
//                         if (isPinned)
//                           const Icon(Icons.push_pin,
//                               size: 14, color: Colors.red),
//                       ],
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       announcement['content'] ?? '',
//                       style: TextStyle(
//                         color: isDark ? Colors.grey[300] : Colors.grey[700],
//                       ),
//                       maxLines: 2,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       _formatTime(DateTime.parse(announcement['created_at'])),
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: textColor.withOpacity(0.7),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   String _formatTime(DateTime time) {
//     final now = DateTime.now();
//     final difference = now.difference(time);

//     if (difference.inMinutes < 1) return 'Just now';
//     if (difference.inHours < 1) return '${difference.inMinutes}m ago';
//     if (difference.inDays < 1) return '${difference.inHours}h ago';
//     if (difference.inDays < 7) return '${difference.inDays}d ago';
//     return '${time.day}/${time.month}/${time.year}';
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     final course = widget.chat.courseData ?? {};
//     final courseCode = course['code'] ?? 'N/A';
//     final courseName = course['name'] ?? 'Course';

//     return Scaffold(
//       backgroundColor:
//           isDark ? AppColors.darkBackground : AppColors.lightBackground,
//       appBar: AppBar(
//         backgroundColor:
//             isDark ? AppColors.darkSurface : AppColors.lightSurface,
//         elevation: 0,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               courseCode,
//               style: const TextStyle(
//                 fontSize: 14,
//                 fontWeight: FontWeight.w600,
//               ),
//             ),
//             Text(
//               courseName,
//               style: TextStyle(
//                 fontSize: 12,
//                 color: isDark ? Colors.grey[400] : Colors.grey[600],
//               ),
//             ),
//           ],
//         ),
//         actions: [
//           if (_isTeacher)
//             PopupMenuButton<String>(
//               icon: const Icon(Icons.more_vert),
//               onSelected: (value) {
//                 if (value == 'announcement') {
//                   _createAnnouncement(context);
//                 } else if (value == 'settings') {
//                   // TODO: Course group settings
//                 }
//               },
//               itemBuilder: (context) => [
//                 const PopupMenuItem(
//                   value: 'announcement',
//                   child: Row(
//                     children: [
//                       Icon(Icons.announcement, size: 20),
//                       SizedBox(width: 8),
//                       Text('Create Announcement'),
//                     ],
//                   ),
//                 ),
//                 const PopupMenuItem(
//                   value: 'settings',
//                   child: Row(
//                     children: [
//                       Icon(Icons.settings, size: 20),
//                       SizedBox(width: 8),
//                       Text('Course Settings'),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//         ],
//       ),
//       body: _isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : Column(
//               children: [
//                 // Announcements section
//                 if (_announcements.isNotEmpty)
//                   SizedBox(
//                     height: 120,
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Padding(
//                           padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
//                           child: Text(
//                             'Announcements',
//                             style: TextStyle(
//                               fontSize: 16,
//                               fontWeight: FontWeight.w600,
//                               color: isDark ? Colors.white : Colors.black,
//                             ),
//                           ),
//                         ),
//                         Expanded(
//                           child: ListView.builder(
//                             scrollDirection: Axis.horizontal,
//                             padding: const EdgeInsets.symmetric(horizontal: 8),
//                             itemCount: _announcements.length,
//                             itemBuilder: (context, index) {
//                               return SizedBox(
//                                 width: 300,
//                                 child: _buildAnnouncementBanner(
//                                   _announcements[index],
//                                   context,
//                                   isDark,
//                                 ),
//                               );
//                             },
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),

//                 // Messages section
//                 Expanded(
//                   child: _messages.isEmpty
//                       ? Center(
//                           child: Column(
//                             mainAxisAlignment: MainAxisAlignment.center,
//                             children: [
//                               Icon(
//                                 Icons.forum_outlined,
//                                 size: 64,
//                                 color: isDark
//                                     ? Colors.grey[600]
//                                     : Colors.grey[400],
//                               ),
//                               const SizedBox(height: 16),
//                               Text(
//                                 'No messages yet',
//                                 style: TextStyle(
//                                   fontSize: 18,
//                                   fontWeight: FontWeight.w500,
//                                   color: isDark
//                                       ? Colors.grey[400]
//                                       : Colors.grey[600],
//                                 ),
//                               ),
//                               const SizedBox(height: 8),
//                               Text(
//                                 'Start the conversation!',
//                                 style: TextStyle(
//                                   fontSize: 14,
//                                   color: isDark
//                                       ? Colors.grey[500]
//                                       : Colors.grey[700],
//                                 ),
//                               ),
//                             ],
//                           ),
//                         )
//                       : ListView.builder(
//                           controller: _scrollController,
//                           padding: const EdgeInsets.all(8),
//                           itemCount: _messages.length,
//                           itemBuilder: (context, index) {
//                             final message = _messages[index];
//                             final isMe = message.isMe;

//                             bool showTime = index == 0 ||
//                                 _messages[index - 1]
//                                         .timestamp
//                                         .difference(message.timestamp)
//                                         .inMinutes >
//                                     5;

//                             return MessageBubble(
//                               message: message,
//                               isMe: isMe,
//                               showTime: showTime,
//                               showStatus: isMe,
//                               onDelete: () {
//                                 // optional delete handler if needed
//                               },
//                             );
//                           },
//                         ),
//                 ),

//                 // Message input
//                 Container(
//                   padding:
//                       const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//                   decoration: BoxDecoration(
//                     color:
//                         isDark ? AppColors.darkSurface : AppColors.lightSurface,
//                     border: Border(
//                       top: BorderSide(
//                         color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
//                       ),
//                     ),
//                   ),
//                   child: Row(
//                     children: [
//                       Expanded(
//                         child: TextField(
//                           controller: _messageController,
//                           decoration: InputDecoration(
//                             hintText: 'Type message...',
//                             hintStyle: TextStyle(
//                               color:
//                                   isDark ? Colors.grey[500] : Colors.grey[600],
//                             ),
//                             border: OutlineInputBorder(
//                               borderRadius: BorderRadius.circular(24),
//                               borderSide: BorderSide.none,
//                             ),
//                             filled: true,
//                             fillColor:
//                                 isDark ? Colors.grey[900] : Colors.grey[100],
//                             contentPadding: const EdgeInsets.symmetric(
//                               horizontal: 16,
//                               vertical: 12,
//                             ),
//                           ),
//                           maxLines: null,
//                         ),
//                       ),
//                       const SizedBox(width: 8),
//                       _isSending
//                           ? const Padding(
//                               padding: EdgeInsets.all(8.0),
//                               child: SizedBox(
//                                 width: 24,
//                                 height: 24,
//                                 child:
//                                     CircularProgressIndicator(strokeWidth: 2),
//                               ),
//                             )
//                           : IconButton(
//                               onPressed: _sendMessage,
//                               icon: Icon(
//                                 Icons.send,
//                                 color: _messageController.text.trim().isNotEmpty
//                                     ? AppColors.primaryBlue
//                                     : (isDark
//                                         ? Colors.grey[500]
//                                         : Colors.grey[400]),
//                               ),
//                             ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//     );
//   }

//   Future<void> _createAnnouncement(BuildContext context) async {
//     await Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (context) => AnnouncementScreen(
//           courseGroup: widget.courseGroup,
//           isTeacher: _isTeacher,
//         ),
//       ),
//     ).then((_) => _loadAnnouncements());
//   }

//   @override
//   void dispose() {
//     _messageController.dispose();
//     _scrollController.dispose();
//     super.dispose();
//   }
// }
