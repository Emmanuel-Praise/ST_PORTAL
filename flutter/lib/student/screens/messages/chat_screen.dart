// lib/student/screens/messages/chat_screen.dart

import 'package:catuc/student/screens/messages/data/chat_data.dart';
import 'package:catuc/student/screens/messages/data/user_data.dart';
import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import '../../../theme/app_colors.dart';
import './widgets/message_bubble.dart';
import './group/group_info_screen.dart';
import 'package:catuc/services/messaging_service.dart';
import 'package:catuc/services/websocket_service.dart';
import 'package:catuc/services/offline_storage_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:catuc/student/screens/messages/profile/profile_screen.dart';

class ChatScreen extends StatefulWidget {
  final Chat chat;
  final bool isCourseChat;

  const ChatScreen({
    super.key,
    required this.chat,
    this.isCourseChat = false,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final MessagingService _messagingService = MessagingService();
  final WebSocketService _webSocketService = WebSocketService();
  final List<Message> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  String? _currentUserId;
  Timer? _typingTimer;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  bool _isOnline = true;

  // For tracking read receipts
  final Set<String> _readReceiptsSent = {};

  @override
  void initState() {
    super.initState();
    _initializeChat();
    _checkConnectivity();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Send read receipts after the chat is loaded
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _sendReadReceiptsForVisibleMessages();
      }
    });
  }

  Future<void> _initializeChat() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _currentUserId = prefs.getString('user_id') ?? '0';
      print('👤 Current User ID: $_currentUserId');

      await _messagingService.initialize();

      _setupWebSocket();

      await _loadMessages();

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error initializing chat: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _checkConnectivity() async {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      (List<ConnectivityResult> results) {
        if (mounted) {
          setState(() {
            _isOnline = !results.contains(ConnectivityResult.none);
          });

          if (_isOnline) {
            _sendPendingMessages();
          }
        }
      },
    );

    final connectivityResult = await Connectivity().checkConnectivity();
    if (mounted) {
      setState(() {
        _isOnline = connectivityResult != ConnectivityResult.none;
      });
    }
  }

  void _setupWebSocket() {
    _webSocketService.setOnMessageCallback(_handleNewMessage);
    _webSocketService.setOnMessageReadCallback(_handleMessageRead);

    _webSocketService.setOnConnectedCallback(() {
      print('✅ WebSocket connected, joining conversation: ${widget.chat.id}');
      _webSocketService.joinConversation(widget.chat.id);
    });

    _webSocketService.connect();
  }

  void _handleMessageRead(String messageId) {
    print('✅ Server notified that message $messageId was read by recipient');

    if (mounted) {
      setState(() {
        // Update the message status to read
        for (int i = 0; i < _messages.length; i++) {
          if (_messages[i].id == messageId && _messages[i].isMe) {
            _messages[i] = _messages[i].copyWith(
              status: MessageStatus.read,
              isRead: true,
            );
            print('✅ My message $messageId was read by recipient');
            break;
          }
        }
      });
    }
  }

  Future<void> _loadMessages() async {
    try {
      print('📥 Loading messages for conversation: ${widget.chat.id}');

      final apiMessages = await _messagingService.getMessages(widget.chat.id);
      print('📡 API returned ${apiMessages.length} messages');

      // Set isMe and status for each message - CORRECT LOGIC
      final updatedMessages = apiMessages.map((msg) {
        final isMyMessage = msg.senderId == (_currentUserId ?? '0');

        // IMPORTANT: For my messages, the API returns isRead = true if RECIPIENT read it
        // For other's messages, the API returns isRead = true if I read it

        MessageStatus status;

        if (isMyMessage) {
          // MY MESSAGES: Status depends on what recipient did
          if (msg.isRead) {
            // Recipient read it
            status = MessageStatus.read;
          } else if (msg.deliveredAt != null || (msg.isDelivered ?? false)) {
            // Delivered to recipient
            status = MessageStatus.delivered;
          } else {
            // Just sent
            status = MessageStatus.sent;
          }
        } else {
          // OTHERS' MESSAGES: Status depends on what I did
          if (msg.isRead) {
            // I read it
            status = MessageStatus.read;
          } else {
            // I haven't read it yet, so show as delivered
            status = MessageStatus.delivered;
          }
        }

        return msg.copyWith(
          isMe: isMyMessage,
          status: status,
        );
      }).toList();

      if (updatedMessages.isNotEmpty && mounted) {
        setState(() {
          _messages.clear();
          _messages.addAll(updatedMessages);
        });

        await OfflineStorageService.cacheMessages(
            widget.chat.id, updatedMessages);
      } else if (apiMessages.isEmpty) {
        print('📭 No messages found for this conversation');
        if (mounted) {
          _loadDemoMessages();
        }
      }

      // Scroll to bottom
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients && mounted) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      print('❌ Error loading messages: $e');
      if (mounted) {
        _loadDemoMessages();
      }
    }
  }

  void _loadDemoMessages() {
    setState(() {
      _messages.clear();
      _messages.addAll([
        Message(
          id: '1',
          senderId:
              widget.chat.isGroup ? '1' : (_currentUserId == '0' ? '1' : '0'),
          text: widget.chat.lastMessage?.text ?? 'Hello! How are you?',
          timestamp: DateTime.now().subtract(const Duration(hours: 1)),
          isRead: false,
          isMe: false,
          status: MessageStatus.sent,
        ),
        Message(
          id: '2',
          senderId: _currentUserId ?? '0',
          text: 'I\'m doing well, thanks!',
          timestamp: DateTime.now().subtract(const Duration(minutes: 45)),
          isRead: false,
          isMe: true,
          status: MessageStatus.sent,
        ),
        Message(
          id: '3',
          senderId:
              widget.chat.isGroup ? '2' : (_currentUserId == '0' ? '1' : '0'),
          text: 'Did you finish the assignment?',
          timestamp: DateTime.now().subtract(const Duration(minutes: 30)),
          isRead: false,
          isMe: false,
          status: MessageStatus.sent,
        ),
      ]);
    });
  }

  void _handleNewMessage(Map<String, dynamic> messageData) {
    print('📨 New message received: $messageData');

    // Check if this is a read receipt notification
    if (messageData['type'] == 'message_read') {
      final messageId = messageData['message_id']?.toString();
      final readBy = messageData['read_by']?.toString();

      if (messageId != null && mounted) {
        setState(() {
          // Find the message and update its status to read
          for (int i = 0; i < _messages.length; i++) {
            if (_messages[i].id == messageId && _messages[i].isMe) {
              _messages[i] = _messages[i].copyWith(
                status: MessageStatus.read,
                isRead: true,
              );
              print('✅ Message $messageId marked as read by $readBy');
              break;
            }
          }
        });
      }
      return;
    }

    // Handle new message
    if (messageData['type'] == 'new_message' && mounted) {
      setState(() {
        try {
          final isMyMessage =
              (messageData['message']?['sender_id']?.toString() ??
                      messageData['sender_id']?.toString() ??
                      '0') ==
                  _currentUserId;

          final newMessage = Message(
            id: messageData['message']?['id']?.toString() ??
                'temp_${DateTime.now().millisecondsSinceEpoch}',
            senderId: messageData['message']?['sender_id']?.toString() ??
                messageData['sender_id']?.toString() ??
                '0',
            text: messageData['message']?['content'] ??
                messageData['content'] ??
                messageData['text'] ??
                '',
            timestamp: DateTime.now(),
            isRead: false,
            isMe: isMyMessage,
            status: isMyMessage ? MessageStatus.sent : MessageStatus.delivered,
          );
          _messages.add(newMessage);

          // If it's a message from someone else, send read receipt
          if (!isMyMessage) {
            _sendReadReceipt(newMessage.id);
          }
        } catch (e) {
          print('❌ Error parsing new message: $e');
        }
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients && mounted) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _sendMessageToAPI(Message tempMessage, String text) async {
    try {
      print('📤 Sending message via REST API...');
      final sentMessage = await _messagingService.sendMessage(
        conversationId: widget.chat.id,
        content: text,
      );

      if (sentMessage != null && mounted) {
        print('✅ Message sent successfully');

        // The message should come back with correct status
        final updatedMessage = sentMessage.copyWith(
          isMe: true,
          status:
              MessageStatus.sent, // Initially sent, will update via WebSocket
        );

        setState(() {
          final index = _messages.indexWhere((m) => m.id == tempMessage.id);
          if (index != -1) {
            _messages[index] = updatedMessage;
          }
        });

        if (_webSocketService.isConnected) {
          print('📤 Also sending via WebSocket...');
          _webSocketService.sendMessage(
            conversationId: widget.chat.id,
            content: text,
          );
        }
      } else {
        await _storeMessageOffline(tempMessage, text);
      }
    } catch (e) {
      print('❌ Error sending message: $e');
      await _storeMessageOffline(tempMessage, text);
    }
  }

  void _sendReadReceiptsForVisibleMessages() {
    // Only for messages from others that I haven't read yet
    final unreadMessages = _messages
        .where((msg) =>
            !msg.isMe &&
            msg.status != MessageStatus.read &&
            !_readReceiptsSent.contains(msg.id))
        .toList();

    print('📋 Found ${unreadMessages.length} unread messages from others');

    for (final message in unreadMessages) {
      _sendReadReceipt(message.id);
    }
  }

  Future<void> _sendReadReceipt(String messageId) async {
    // Don't send duplicate read receipts
    if (_readReceiptsSent.contains(messageId)) {
      return;
    }

    _readReceiptsSent.add(messageId);

    try {
      print('👁️ Sending read receipt for message: $messageId');

      // Send via WebSocket
      if (_webSocketService.isConnected) {
        _webSocketService.sendReadReceipt(messageId, widget.chat.id);
      }

      // Also send via REST API as backup
      await _messagingService.markMessageAsRead(messageId);

      // Update local state for this message
      setState(() {
        final index = _messages.indexWhere((m) => m.id == messageId);
        if (index != -1 && !_messages[index].isMe) {
          _messages[index] = _messages[index].copyWith(
            status: MessageStatus.read,
            isRead: true,
          );
        }
      });
    } catch (e) {
      print('❌ Error sending read receipt: $e');
      _readReceiptsSent.remove(messageId);
    }
  }

  Future<void> _storeMessageOffline(Message tempMessage, String text) async {
    try {
      await OfflineStorageService.storePendingMessage(
        conversationId: widget.chat.id,
        content: text,
        messageType: 'text',
      );

      if (mounted) {
        setState(() {
          final index = _messages.indexWhere((m) => m.id == tempMessage.id);
          if (index != -1) {
            final pendingMessage = tempMessage.copyWith(
              text: '$text (Pending)',
              status: MessageStatus.sent,
            );
            _messages[index] = pendingMessage;
          }
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message saved offline. Will send when connected.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      print('❌ Error storing offline: $e');
      if (mounted) {
        setState(() {
          _messages.removeWhere((m) => m.id == tempMessage.id);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save message'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _sendPendingMessages() async {
    final pendingMessages = OfflineStorageService.getPendingMessages();

    for (var pending in pendingMessages) {
      try {
        final sentMessage = await _messagingService.sendMessage(
          conversationId: pending['conversation_id'],
          content: pending['content'],
          messageType: pending['message_type'],
        );

        if (sentMessage != null) {
          await OfflineStorageService.removePendingMessage(pending['id']);

          if (pending['conversation_id'] == widget.chat.id && mounted) {
            setState(() {
              final index = _messages.indexWhere(
                  (m) => m.text.contains('${pending['content']} (Pending)'));
              if (index != -1) {
                _messages[index] = sentMessage.copyWith(
                  isMe: true,
                  status: MessageStatus.sent,
                );
              }
            });
          }
        }
      } catch (e) {
        print('❌ Error sending pending message: $e');
      }
    }
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() {
      _isSending = true;
    });

    // Create temp message with status = sent
    final tempMessage = Message(
      id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
      senderId: _currentUserId ?? '0',
      text: text,
      timestamp: DateTime.now(),
      isRead: false,
      isMe: true,
      status: MessageStatus.sent,
    );

    setState(() {
      _messages.add(tempMessage);
      _messageController.clear();
    });

    // Scroll to show new message
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients && mounted) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });

    // Send to API
    if (_isOnline) {
      await _sendMessageToAPI(tempMessage, text);
    } else {
      await _storeMessageOffline(tempMessage, text);
    }

    if (mounted) {
      setState(() {
        _isSending = false;
      });
    }
  }

  void _onTextChanged(String text) {
    _typingTimer?.cancel();

    if (text.isNotEmpty) {
      _typingTimer = Timer(const Duration(seconds: 1), () {
        if (_webSocketService.isConnected && text.isNotEmpty) {
          try {
            _webSocketService.sendTypingIndicator(widget.chat.id);
          } catch (e) {
            print('⚠️ sendTypingIndicator not available: $e');
          }
        }
      });
    }
  }

  Future<void> _deleteMessage(String messageId) async {
    try {
      final success =
          await _messagingService.deleteMessageForEveryone(messageId);

      if (success && mounted) {
        setState(() {
          _messages.removeWhere((m) => m.id == messageId);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message deleted'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to delete message'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('❌ Error deleting message: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  // Helper methods for user type display
  Color _getUserTypeColor(String chatName) {
    if (chatName.toLowerCase().contains('dean') || chatName.contains('DEAN')) {
      return Colors.purple;
    } else if (chatName.toLowerCase().contains('staff') ||
        chatName.contains('STAFF') ||
        chatName.toLowerCase().contains('teacher')) {
      return Colors.orange;
    }
    return AppColors.primaryBlue;
  }

  Color _getUserTypeBadgeColor(String chatName) {
    if (chatName.toLowerCase().contains('dean') || chatName.contains('DEAN')) {
      return Colors.purple;
    } else if (chatName.toLowerCase().contains('staff') ||
        chatName.contains('STAFF') ||
        chatName.toLowerCase().contains('teacher')) {
      return Colors.orange;
    }
    return Colors.green;
  }

  String _getUserTypeInitial(String chatName) {
    if (chatName.toLowerCase().contains('dean') || chatName.contains('DEAN')) {
      return 'D';
    } else if (chatName.toLowerCase().contains('staff') ||
        chatName.contains('STAFF')) {
      return 'S';
    } else if (chatName.toLowerCase().contains('teacher')) {
      return 'T';
    }
    return 'S';
  }

  String _getUserTypeLabel(String chatName) {
    if (chatName.toLowerCase().contains('dean') || chatName.contains('DEAN')) {
      return 'DEAN';
    } else if (chatName.toLowerCase().contains('staff') ||
        chatName.contains('STAFF')) {
      return 'STAFF';
    } else if (chatName.toLowerCase().contains('teacher')) {
      return 'TEACHER';
    }
    return 'STUDENT';
  }

  void _showDeleteConfirmation(String messageId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Message'),
        content: const Text('Are you sure you want to delete this message?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteMessage(messageId);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool hasMessages = _messages.isNotEmpty;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor:
            isDark ? AppColors.darkSurface : AppColors.lightSurface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: InkWell(
          onTap: () {
            if (widget.chat.isGroup) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => GroupInfoScreen(
                    chat: widget.chat,
                    isCourseGroup: widget.isCourseChat,
                  ),
                ),
              );
            } else {
              String? otherUserId;
              if (_currentUserId != null) {
                for (var participant in widget.chat.participants) {
                  if (participant != _currentUserId) {
                    otherUserId = participant;
                    break;
                  }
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
            }
          },
          child: Row(
            children: [
              Stack(
                children: [
                  // Avatar with user type indicator
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _getUserTypeColor(widget.chat.name),
                    ),
                    child: Center(
                      child: Text(
                        widget.chat.name.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  // User type badge
                  if (!widget.chat.isGroup)
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: _getUserTypeBadgeColor(widget.chat.name),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Center(
                          child: Text(
                            _getUserTypeInitial(widget.chat.name),
                            style: const TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.chat.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (widget.chat.isGroup)
                      Text(
                        '${widget.chat.participants.length} members',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    if (!widget.chat.isGroup)
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getUserTypeBadgeColor(widget.chat.name)
                                  .withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              _getUserTypeLabel(widget.chat.name),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: _getUserTypeBadgeColor(widget.chat.name),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            widget.chat.lastActive != null &&
                                    DateTime.now()
                                            .difference(widget.chat.lastActive!)
                                            .inMinutes <
                                        5
                                ? 'Online'
                                : 'Offline',
                            style: TextStyle(
                              fontSize: 12,
                              color: widget.chat.lastActive != null &&
                                      DateTime.now()
                                              .difference(
                                                  widget.chat.lastActive!)
                                              .inMinutes <
                                          5
                                  ? Colors.green
                                  : (isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (widget.chat.isGroup)
            IconButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => GroupInfoScreen(
                      chat: widget.chat,
                      isCourseGroup: widget.isCourseChat,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.info_outline),
              tooltip: 'Group Info',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: !hasMessages
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline,
                                size: 64,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No messages yet',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Send the first message!',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                          .withOpacity(0.7)
                                      : AppColors.lightTextSecondary
                                          .withOpacity(0.7),
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(8),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            final message = _messages[index];
                            final isMe = message.isMe;

                            bool showTime = false;
                            if (index == 0) {
                              showTime = true;
                            } else if (index > 0) {
                              final previousMessage = _messages[index - 1];
                              final timeDiff = message.timestamp
                                  .difference(previousMessage.timestamp);
                              showTime = timeDiff.inMinutes > 5;
                            }

                            // Show status for ALL my messages
                            final showStatus = isMe;

                            return MessageBubble(
                              message: message,
                              isMe: isMe,
                              showTime: showTime,
                              showStatus: showStatus,
                              onDelete: () =>
                                  _showDeleteConfirmation(message.id),
                            );
                          },
                        ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color:
                        isDark ? AppColors.darkSurface : AppColors.lightSurface,
                    border: Border(
                      top: BorderSide(
                        color: isDark
                            ? AppColors.darkSurface.withOpacity(0.5)
                            : Colors.grey.shade300,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          onChanged: _onTextChanged,
                          onSubmitted: (_) => _sendMessage(),
                          decoration: InputDecoration(
                            hintText: widget.isCourseChat
                                ? 'Message in ${widget.chat.name}...'
                                : 'Type a message...',
                            hintStyle: TextStyle(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: isDark
                                ? AppColors.darkBackground
                                : Colors.grey.shade100,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          maxLines: null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _isSending
                          ? const Padding(
                              padding: EdgeInsets.all(8.0),
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : IconButton(
                              onPressed: _sendMessage,
                              icon: Icon(
                                Icons.send,
                                color: _messageController.text.trim().isNotEmpty
                                    ? AppColors.primaryBlue
                                    : (isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary),
                              ),
                              tooltip: 'Send',
                            ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    _typingTimer?.cancel();

    try {
      _webSocketService.leaveConversation(widget.chat.id);
    } catch (e) {
      print('⚠️ leaveConversation not available: $e');
    }

    try {
      _webSocketService.disconnect();
    } catch (e) {
      print('⚠️ disconnect not available: $e');
    }

    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
