// lib/services/messaging_service.dart - UPDATED VERSION
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:catuc/base_url/base_url.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:catuc/student/screens/messages/data/chat_data.dart';
import 'package:catuc/student/screens/messages/data/user_data.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class MessagingService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/messaging';
  
  final AuthService _authService = AuthService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  Timer? _refreshTimer;

  MessagingService();

  Future<void> initialize() async {
    print('🚀 MessagingService initializing...');
    final isLoggedIn = await _authService.isLoggedIn();
    print('🔑 Is logged in: $isLoggedIn');
  }

  // ✅ UPDATED: Get headers from AuthService (which knows where tokens are stored)
  Future<Map<String, String>> _getHeaders() async {
    try {
      print('🔍 MessagingService: Getting headers...');
      
      // FIRST: Try to get headers from AuthService (it knows where tokens are)
      try {
        final authHeaders = await _authService.getAuthHeaders();
        if (authHeaders.containsKey('Authorization')) {
          print('✅ Got headers from AuthService');
          return authHeaders;
        }
      } catch (e) {
        print('⚠️ AuthService.getAuthHeaders() failed: $e');
      }
      
      // SECOND: Try to get token from FlutterSecureStorage directly
      final secureToken = await _secureStorage.read(key: 'auth_token');
      print('🔐 Token from FlutterSecureStorage: ${secureToken != null ? "EXISTS" : "NULL"}');
      
      if (secureToken != null && secureToken.isNotEmpty) {
        print('✅ Using token from FlutterSecureStorage');
        return {
          'Content-Type': 'application/json',
          'Authorization': 'Token $secureToken',
        };
      }
      
      // THIRD: Try SharedPreferences (for backward compatibility)
      final prefs = await SharedPreferences.getInstance();
      final spToken = prefs.getString('auth_token');
      print('📱 Token from SharedPreferences: ${spToken != null ? "EXISTS" : "NULL"}');
      
      if (spToken != null && spToken.isNotEmpty) {
        print('🔄 Using token from SharedPreferences (legacy)');
        // Also copy to secure storage for future use
        await _secureStorage.write(key: 'auth_token', value: spToken);
        return {
          'Content-Type': 'application/json',
          'Authorization': 'Token $spToken',
        };
      }
      
      // FOURTH: Get token directly from AuthService
      final authToken = await _authService.getToken();
      if (authToken != null && authToken.isNotEmpty) {
        print('✅ Got token from AuthService.getToken()');
        return {
          'Content-Type': 'application/json',
          'Authorization': 'Token $authToken',
        };
      }
      
      print('❌ No authentication token found in any storage');
      throw Exception('No authentication token');
    } catch (e) {
      print('❌ Error getting headers: $e');
      rethrow;
    }
  }

// In messaging_service.dart - Add this method
Future<List<User>> getContacts() async {
  try {
    final headers = await _getHeaders();
    final url = '$_baseUrl/contacts/';
    print('📡 Getting contacts from: $url');

    final response = await http.get(
      Uri.parse(url),
      headers: headers,
    );

    print('📡 Status: ${response.statusCode}');

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = json.decode(response.body);
      final List<dynamic> contacts = data['contacts'] ?? [];
      print('✅ Found ${contacts.length} contacts');

      List<User> users = [];
      for (var userJson in contacts) {
        try {
          users.add(User.fromJson(userJson));
        } catch (e) {
          print('❌ Error converting contact: $e');
        }
      }
      return users;
    } else {
      print('❌ Failed to get contacts: ${response.body}');
      return [];
    }
  } catch (e) {
    print('❌ Error getting contacts: $e');
    return [];
  }
}

  // ✅ USER SEARCH - API CALL ONLY
// In messaging_service.dart - Update searchUsers method
Future<List<User>> searchUsers(String query) async {
  try {
    print('🔍 Searching users: "$query"');
    final headers = await _getHeaders();
    
    // Use different endpoint based on query
    String url;
    if (query.isEmpty) {
      // Get all users (or recent contacts)
      url = '$_baseUrl/search/users/';
    } else {
      url = '$_baseUrl/search/users/?q=${Uri.encodeQueryComponent(query)}';
    }
    
    print('📡 URL: $url');

    final response = await http.get(
      Uri.parse(url),
      headers: headers,
    );

    print('📡 Status: ${response.statusCode}');

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      print('✅ Found ${data.length} users');

      List<User> users = [];
      for (var userJson in data) {
        try {
          // Check if userJson is already a Map
          if (userJson is Map<String, dynamic>) {
            users.add(User.fromJson(userJson));
          } else if (userJson is Map) {
            // Convert to Map<String, dynamic>
            final map = Map<String, dynamic>.from(userJson);
            users.add(User.fromJson(map));
          }
        } catch (e) {
          print('❌ Error converting user: $e');
          print('❌ Problematic user data: $userJson');
        }
      }
      return users;
    } else if (response.statusCode == 401) {
      print('❌ UNAUTHORIZED: Please login first');
      return [];
    } else {
      print('❌ Search failed: ${response.statusCode} - ${response.body}');
      return [];
    }
  } catch (e) {
    print('❌ Search error: $e');
    return [];
  }
}
  // ✅ START PRIVATE CHAT - API CALL ONLY
  Future<Chat?> startPrivateChat(String otherUserId) async {
    try {
      print('💬 Starting chat with user: $otherUserId');
      final headers = await _getHeaders();
      final url = '$_baseUrl/private-chats/start_chat/';
      print('📡 URL: $url');

      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: json.encode({'other_user_id': int.parse(otherUserId)}),
      );

      print('📡 Status: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> data = json.decode(response.body);
        print('✅ Chat created/retrieved successfully');
        return _convertToChat(data);
      } else if (response.statusCode == 401) {
        print('❌ UNAUTHORIZED: Please login first');
        return null;
      } else {
        print('❌ Failed: ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ Error: $e');
      return null;
    }
  }

  // ✅ GET CONVERSATIONS - API CALL ONLY
  Future<List<Chat>> getUserConversations() async {
    try {
      final headers = await _getHeaders();
      final url = '$_baseUrl/conversations/';
      print('📡 Fetching conversations from: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );

      print('📡 Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final dynamic decodedData = json.decode(response.body);
        print('📊 Decoded data type: ${decodedData.runtimeType}');

        List<dynamic> dataList;

        if (decodedData is List) {
          dataList = decodedData;
        } else if (decodedData is Map) {
          if (decodedData.containsKey('results')) {
            dataList = decodedData['results'] as List<dynamic>;
          } else if (decodedData.containsKey('data')) {
            dataList = decodedData['data'] as List<dynamic>;
          } else {
            return [];
          }
        } else {
          return [];
        }

        print('✅ Got ${dataList.length} conversations from API');

        final List<Chat> conversations = [];

        for (var i = 0; i < dataList.length; i++) {
          try {
            if (dataList[i] is Map<String, dynamic>) {
              final convJson = dataList[i] as Map<String, dynamic>;

              // Get last message
              Message? lastMessage;
              final lastMessageData = convJson['last_message'];

              if (lastMessageData != null &&
                  lastMessageData is Map<String, dynamic>) {
                lastMessage = Message.fromJson(lastMessageData);
              }

              // Get participants
              final participants = <String>[];
              final participantsData = convJson['participants'];

              if (participantsData is List) {
                for (var p in participantsData) {
                  if (p is Map<String, dynamic> &&
                      p['user'] is Map<String, dynamic>) {
                    final user = p['user'] as Map<String, dynamic>;
                    if (user['id'] != null) {
                      participants.add(user['id'].toString());
                    }
                  }
                }
              }

              // Get conversation info
              String chatName = 'Chat';
              bool isGroup = false;
              final conversationInfo = convJson['conversation_info'];

              if (conversationInfo is Map<String, dynamic>) {
                if (conversationInfo['name'] != null) {
                  chatName = conversationInfo['name'].toString();
                } else if (conversationInfo['other_user'] != null &&
                    conversationInfo['other_user'] is Map<String, dynamic>) {
                  final otherUser =
                      conversationInfo['other_user'] as Map<String, dynamic>;
                  if (otherUser['full_name'] != null) {
                    chatName = otherUser['full_name'].toString();
                  } else if (otherUser['first_name'] != null ||
                      otherUser['last_name'] != null) {
                    final firstName = otherUser['first_name']?.toString() ?? '';
                    final lastName = otherUser['last_name']?.toString() ?? '';
                    chatName = '$firstName $lastName'.trim();
                  } else if (otherUser['username'] != null) {
                    chatName = otherUser['username'].toString();
                  }
                }

                // Check if it's a group
                if (conversationInfo['code'] != null ||
                    conversationInfo['members_count'] != null) {
                  isGroup = true;
                }
              }

              // Get unread count
              int unreadCount = 0;
              if (convJson['unread_count'] != null) {
                if (convJson['unread_count'] is int) {
                  unreadCount = convJson['unread_count'] as int;
                } else if (convJson['unread_count'] is String) {
                  unreadCount =
                      int.tryParse(convJson['unread_count'] as String) ?? 0;
                }
              }

              // Get last active time
              DateTime? lastActive;
              if (convJson['last_active'] != null) {
                final lastActiveStr = convJson['last_active'].toString();
                lastActive = DateTime.tryParse(lastActiveStr)?.toLocal();
              } else if (lastMessage != null) {
                lastActive = lastMessage.timestamp;
              } else if (convJson['updated_at'] != null) {
                final updatedAtStr = convJson['updated_at'].toString();
                lastActive = DateTime.tryParse(updatedAtStr)?.toLocal();
              }

              // Get conversation type
              ChatType chatType = ChatType.private;
              final typeStr =
                  convJson['conversation_type']?.toString().toLowerCase();
              if (typeStr == 'group') {
                chatType = ChatType.group;
              } else if (typeStr == 'course') {
                chatType = ChatType.course;
              }

              // Get conversation ID
              String conversationId = convJson['id']?.toString() ?? 'temp_$i';

              // If it's a private chat, check conversation_info for ID
              if (conversationInfo is Map<String, dynamic> &&
                  conversationInfo['conversation_id'] != null) {
                conversationId = conversationInfo['conversation_id'].toString();
              }

              // Create the chat
              final chat = Chat(
                id: conversationId,
                name: chatName,
                subtitle:
                    lastMessage != null ? lastMessage.text : 'No messages yet',
                avatarUrl: null,
                avatarColor: Colors.blue,
                participants: participants,
                lastMessage: lastMessage,
                lastActive: lastActive,
                type: chatType,
                unreadCount: unreadCount,
                isGroup: isGroup,
                groupCode: conversationInfo is Map<String, dynamic>
                    ? conversationInfo['code']?.toString()
                    : null,
                description: conversationInfo is Map<String, dynamic>
                    ? conversationInfo['description']?.toString()
                    : null,
              );

              conversations.add(chat);
            }
          } catch (e) {
            print('❌ Error converting conversation $i: $e');
          }
        }

        return conversations;
      } else {
        print('❌ Failed to get conversations: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('❌ Error in getUserConversations: $e');
      return [];
    }
  }

  // ✅ CREATE GROUP - API CALL ONLY
  Future<Chat?> createGroup({
    required String name,
    required List<String> memberIds,
    String description = '',
    String? avatar,
    bool isPublic = false,
  }) async {
    try {
      print('📤 Creating group: $name with ${memberIds.length} members');
      final headers = await _getHeaders();
      final url = '$_baseUrl/groups/';
      // Convert member IDs to integers
      final List<int> intMemberIds = memberIds.map(int.parse).toList();

      final response = await http.post(
        Uri.parse(url), // Make sure this is correct
        headers: headers,
        body: json.encode({
          'name': name,
          'description': description,
          'member_ids': intMemberIds,
          'is_public': isPublic,
        }),
      );

      print('📡 Response status: ${response.statusCode}');
      print('📡 Response body: ${response.body}');

      if (response.statusCode == 201) {
        final Map<String, dynamic> data = json.decode(response.body);
        print('✅ Group created successfully');
        print('📦 Group data: $data');

        // Create Chat object from response
        final chat = Chat.fromJson({
          'id': data['conversation_id'] ?? data['id'],
          'conversation_type': 'group',
          'conversation_info': data,
          'unread_count': 0,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });

        print('✅ Created Chat object: ${chat.name}');
        return chat;
      } else {
        print('❌ Failed to create group: ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ Error creating group: $e');
      return null;
    }
  }

// In messaging_service.dart - Update the updateGroupInfo method:

Future<bool> updateGroupInfo({
  required String groupId,
  required String name,
  String? description,
}) async {
  try {

      final headers = await _getHeaders();
    print('📤 Updating group info for ID: $groupId');
    print('📤 New name: $name, description: $description');
    
    // Try different endpoint formats
    final endpoints = [
      '$_baseUrl/groups/$groupId/update_info/',
      '$_baseUrl/groups/$groupId/',  // Standard update endpoint
    ];
    
    for (final endpoint in endpoints) {
      print('🔍 Trying endpoint: $endpoint');
      
      final response = await http.patch(
        Uri.parse(endpoint),
        headers: headers,
        body: json.encode({
          'name': name,
          'description': description ?? '',
        }),
      );

      print('📡 Response from $endpoint: ${response.statusCode}');
      print('📡 Response body: ${response.body}');

      if (response.statusCode == 200) {
        print('✅ Group info updated successfully');
        return true;
      }
    }
    
    print('❌ All endpoints failed');
    return false;
  } catch (e) {
    print('❌ Error updating group info: $e');
    return false;
  }
}

  Future<String?> updateGroupAvatar({
    required String groupId,
    required File imageFile,
  }) async {
    try {
      final headers = await _getHeaders();
      final url = '$_baseUrl/groups/$groupId/update_avatar/';
      final uri = Uri.parse(url);
      final request = http.MultipartRequest('POST', uri);

      // Add headers
      // final headers = _getHeaders();
      headers.remove(
          'Content-Type'); // Multipart request doesn't use application/json
      request.headers.addAll(headers);

      // Add image file
      request.files.add(
        await http.MultipartFile.fromPath(
          'avatar',
          imageFile.path,
        ),
      );

      final response = await request.send();
      final responseData = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final data = json.decode(responseData);
        print('✅ Group avatar updated successfully');
        return data['avatar_url'];
      } else {
        print('❌ Failed to update group avatar: $responseData');
        return null;
      }
    } catch (e) {
      print('❌ Error updating group avatar: $e');
      return null;
    }
  }

  Future<bool> addMembersToGroup({
    required String groupId,
    required List<String> memberIds,
  }) async {
    try {
      final headers = await _getHeaders();
      final url = '$_baseUrl/groups/$groupId/add_member/';
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: json.encode({
          'member_ids': memberIds.map(int.parse).toList(),
        }),
      );

      if (response.statusCode == 200) {
        print('✅ Members added to group successfully');
        return true;
      } else {
        print('❌ Failed to add members: ${response.body}');
        return false;
      }
    } catch (e) {
      print('❌ Error adding members: $e');
      return false;
    }
  }

  Future<bool> removeMemberFromGroup({
    required String groupId,
    required String memberId,
  }) async {
    try {
      final headers = await _getHeaders();
      final url = '$_baseUrl/groups/$groupId/remove_member/';
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: json.encode({
          'member_id': int.parse(memberId),
        }),
      );

      if (response.statusCode == 200) {
        print('✅ Member removed from group successfully');
        return true;
      } else {
        print('❌ Failed to remove member: ${response.body}');
        return false;
      }
    } catch (e) {
      print('❌ Error removing member: $e');
      return false;
    }
  }

  // ✅ JOIN GROUP - API CALL ONLY
// lib/services/messaging_service.dart - Update joinGroupByInvite method
// lib/services/messaging_service.dart - Fixed joinGroupByInvite method
Future<Chat?> joinGroupByInvite(String groupCode) async {
  try {
    final headers = await _getHeaders();
    final url = '$_baseUrl/groups/join_group/';
    
    print('🔗 Joining group with code: $groupCode');
    print('📡 URL: $url');

    final response = await http.post(
      Uri.parse(url),
      headers: headers,
      body: json.encode({'code': groupCode}),
    );

    print('📡 Status: ${response.statusCode}');
    print('📡 Response body: ${response.body}');

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = json.decode(response.body);
      print('✅ Successfully joined group');
      
      // Create Chat object from response
      final chat = Chat.fromJson({
        'id': data['conversation_id'] ?? data['id']?.toString(),
        'conversation_type': 'group',
        'conversation_info': data,
        'unread_count': 0,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
        'last_active': DateTime.now().toIso8601String(),
      });
      
      print('✅ Created chat: ${chat.name}');
      return chat;
      
    } else if (response.statusCode == 401) {
      print('❌ UNAUTHORIZED: Please login first');
      throw Exception('Please login first');
    } else if (response.statusCode == 404) {
      final errorData = json.decode(response.body);
      final errorMessage = errorData['error'] ?? 'Group not found';
      print('❌ Group not found: $errorMessage');
      throw Exception(errorMessage);
    } else if (response.statusCode == 403 || response.statusCode == 400) {
      final errorData = json.decode(response.body);
      final errorMessage = errorData['error'] ?? 'Failed to join group';
      print('❌ Failed to join: $errorMessage');
      throw Exception(errorMessage);
    } else {
      print('❌ Server error: ${response.statusCode}');
      throw Exception('Server error: ${response.statusCode}');
    }
  } catch (e) {
    print('❌ Network error: $e');
    rethrow; // Re-throw the error to be handled by the UI
  }
}

  // ✅ GET MESSAGES - API CALL ONLY
  Future<List<Message>> getMessages(String conversationId) async {
    try {
      final headers = await _getHeaders();
      final url = '$_baseUrl/conversations/$conversationId/messages/';
      print('📡 Getting messages from: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );

      print('📡 Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final dynamic decodedData = json.decode(response.body);
        print('📊 Decoded data type: ${decodedData.runtimeType}');

        List<dynamic> dataList;

        if (decodedData is List) {
          print('✅ API returned a List directly');
          dataList = decodedData;
        } else if (decodedData is Map) {
          print('📦 API returned a Map');
          if (decodedData.containsKey('results')) {
            dataList = decodedData['results'] as List<dynamic>;
          } else if (decodedData.containsKey('data')) {
            dataList = decodedData['data'] as List<dynamic>;
          } else {
            print('❌ Unknown Map structure');
            return [];
          }
        } else {
          print('❌ Unexpected response type');
          return [];
        }

        print('✅ Found ${dataList.length} messages');

        List<Message> messages = [];
        for (var i = 0; i < dataList.length; i++) {
          try {
            if (dataList[i] is Map) {
              final msgJson = dataList[i] as Map<String, dynamic>;
              final message = Message.fromJson(msgJson);
              messages.add(message);
            }
          } catch (e) {
            print('❌ Error converting message $i: $e');
          }
        }

        messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        print('📊 Converted ${messages.length} messages successfully');

        return messages;
      } else {
        print('❌ Failed: ${response.statusCode} - ${response.body}');
        return [];
      }
    } catch (e) {
      print('❌ Error getting messages: $e');
      return [];
    }
  }

  // ✅ SEND MESSAGE - API CALL ONLY
  Future<Message?> sendMessage({
    required String conversationId,
    required String content,
    String messageType = 'text',
  }) async {
    try {
      final headers = await _getHeaders();
      final url = '$_baseUrl/messages/';

      final body = {
        'conversation': conversationId,
        'content': content,
        'message_type': messageType,
      };

      print('📤 Sending message to: $conversationId');

      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: json.encode(body),
      );

      print('📤 Status: ${response.statusCode}');

      if (response.statusCode == 201) {
        final Map<String, dynamic> data = json.decode(response.body);
        return Message.fromJson(data);
      } else if (response.statusCode == 401) {
        print('❌ UNAUTHORIZED: Please login first');
        return null;
      } else {
        print('❌ Failed: ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ Error: $e');
      return null;
    }
  }

  // ✅ DELETE MESSAGE - API CALL ONLY
  Future<bool> deleteMessageForEveryone(String messageId) async {
    try {
      final headers = await _getHeaders();
      final url = '$_baseUrl/messages/$messageId/delete_for_everyone/';

      final response = await http.delete(
        Uri.parse(url),
        headers: headers,
      );

      print('🗑️ Delete status: ${response.statusCode}');
      return response.statusCode == 200;
    } catch (e) {
      print('❌ Delete error: $e');
      return false;
    }
  }

  // ✅ MARK AS READ - API CALL ONLY
  Future<bool> markAsRead(String conversationId) async {
    try {
      final headers = await _getHeaders();
      final url = '$_baseUrl/conversations/$conversationId/mark_as_read/';

      final response = await http.post(
        Uri.parse(url),
        headers: headers,
      );

      return response.statusCode == 200;
    } catch (e) {
      print('❌ Error: $e');
      return false;
    }
  }

  // ✅ MARK MESSAGE AS READ - API CALL ONLY
  Future<bool> markMessageAsRead(String messageId) async {
    try {
      final headers = await _getHeaders();
      final url = '$_baseUrl/messages/$messageId/mark-read/';
      print('👁️ Marking message as read: $messageId');

      final response = await http.post(
        Uri.parse(url),
        headers: headers,
      );

      print('📡 Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        print('✅ Successfully marked message as read');
        return true;
      } else {
        print('❌ Failed to mark message as read: ${response.body}');
        return false;
      }
    } catch (e) {
      print('❌ Error marking message as read: $e');
      return false;
    }
  }

  // ✅ CONVERT TO CHAT - PRIVATE HELPER
  Chat? _convertToChat(Map<String, dynamic> data) {
    try {
      print('\n🔄 _convertToChat called with keys: ${data.keys}');

      // Get conversation ID
      String? chatId = data['id']?.toString();

      // If ID is numeric, try to get from conversation_info
      if (chatId != null &&
          !chatId.contains('-') &&
          data['conversation_info'] != null) {
        final info = data['conversation_info'] as Map<String, dynamic>;
        chatId = info['conversation_id']?.toString() ?? chatId;
        print('✅ Updated ID from conversation_info: $chatId');
      }

      if (chatId == null || chatId.isEmpty) {
        print('❌ No conversation ID found');
        return null;
      }

      print('✅ Using ID: $chatId');

      // Create chat with minimal required fields
      final chat = Chat(
        id: chatId,
        name: _extractChatName(data),
        subtitle: 'Tap to start chatting',
        avatarUrl: null,
        avatarColor: Colors.blue,
        participants: _extractParticipants(data),
        lastMessage: null,
        lastActive: DateTime.now().subtract(const Duration(hours: 1)),
        type: _determineChatType(data),
        unreadCount: 0,
        isGroup: _determineChatType(data) == ChatType.group,
      );

      return chat;
    } catch (e) {
      print('❌ _convertToChat error: $e');
      return null;
    }
  }

  String _extractChatName(Map<String, dynamic> data) {
    if (data['conversation_info'] != null && data['conversation_info'] is Map) {
      final info = data['conversation_info'] as Map<String, dynamic>;
      if (info['name'] != null) return info['name'].toString();
      if (info['other_user'] != null && info['other_user'] is Map) {
        final otherUser = info['other_user'] as Map<String, dynamic>;
        if (otherUser['full_name'] != null) {
          return otherUser['full_name'].toString();
        }
      }
    }
    return 'Chat ${data['id']?.toString().substring(0, 8) ?? 'Unknown'}';
  }

  List<String> _extractParticipants(Map<String, dynamic> data) {
    final participants = <String>[];
    if (data['participants'] is List) {
      for (var p in data['participants']) {
        if (p is Map && p['user'] != null && p['user'] is Map) {
          final user = p['user'] as Map<String, dynamic>;
          if (user['id'] != null) participants.add(user['id'].toString());
        }
      }
    }
    return participants.isNotEmpty ? participants : ['unknown'];
  }

  ChatType _determineChatType(Map<String, dynamic> data) {
    final type = data['conversation_type']?.toString().toLowerCase();
    if (type == 'group') return ChatType.group;
    if (type == 'course') return ChatType.course;
    return ChatType.private;
  }

  // ✅ GET UNREAD COUNT - API CALL ONLY
  Future<int> getTotalUnreadCount() async {
    try {
      final conversations = await getUserConversations();
      int total = 0;

      for (final chat in conversations) {
        total += chat.unreadCount;
      }

      return total;
    } catch (e) {
      print('❌ Error getting unread count: $e');
      return 0;
    }
  }

  void dispose() {
    _refreshTimer?.cancel();
  }
}