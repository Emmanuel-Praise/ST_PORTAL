// lib/student/screens/messages/debug/debug_screen.dart
import 'dart:convert';

import 'package:catuc/base_url/base_url.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:catuc/services/messaging_service.dart';
import 'package:catuc/student/screens/messages/data/chat_data.dart';
import 'package:catuc/theme/app_colors.dart';

class MessagingDebugScreen extends StatefulWidget {
  const MessagingDebugScreen({super.key});

  @override
  State<MessagingDebugScreen> createState() => _MessagingDebugScreenState();
}

class _MessagingDebugScreenState extends State<MessagingDebugScreen> {
  final MessagingService _messagingService = MessagingService();
  final List<String> _logs = [];
  List<Chat> _conversations = [];
  String? _currentUserId;
  String? _authToken;
  bool _isLoading = false;
  bool _showRawJson = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _runQuickDiagnostics();
    });
  }

  Future<void> _runQuickDiagnostics() async {
    _addLog('🚀 Running quick diagnostics...');
    await _checkAuthentication();
    await _dumpSharedPreferences();
    await _testRawApiResponse();
  }

  Future<void> _initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _currentUserId = prefs.getString('user_id');
    _authToken = prefs.getString('auth_token');

    await _messagingService.initialize();

    _addLog('🔄 Debug Screen Initialized');
    _addLog('👤 User ID: $_currentUserId');
    _addLog('🔑 Auth Token: ${_authToken != null ? "Present" : "Missing"}');
  }

  void _addLog(String message) {
    setState(() {
      _logs.insert(
          0, '${DateTime.now().toIso8601String().substring(11, 19)}: $message');
      if (_logs.length > 50) _logs.removeLast();
    });
  }

  Future<void> _testGetConversations() async {
    setState(() => _isLoading = true);
    _addLog('📡 Testing: Get Conversations API...');

    try {
      final conversations = await _messagingService.getUserConversations();

      _addLog('✅ Got ${conversations.length} conversations');
      _addLog('📊 Conversation details:');

      for (var i = 0; i < conversations.length; i++) {
        final chat = conversations[i];
        _addLog('  ${i + 1}. ${chat.name}');
        _addLog('     ID: ${chat.id}');
        _addLog('     Type: ${chat.type}');
        _addLog('     Last Active: ${chat.lastActive}');
        _addLog('     Formatted: ${chat.formattedLastActive}');
        _addLog('     Unread: ${chat.unreadCount}');
        _addLog('     Participants: ${chat.participants.length}');
        _addLog('     Is UUID: ${chat.id.contains("-")}');
        _addLog('     ---');
      }

      setState(() {
        _conversations = conversations;
      });

      // Check if we have any private chats
      final privateChats =
          conversations.where((c) => c.type == ChatType.private).toList();
      _addLog('👤 Private Chats: ${privateChats.length}');

      if (privateChats.isEmpty) {
        _addLog('⚠️ WARNING: No private chats found!');
      } else {
        _addLog('✅ Private chats are reaching Flutter');
      }
    } catch (e) {
      _addLog('❌ Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _testSearchUsers() async {
    setState(() => _isLoading = true);
    _addLog('🔍 Testing: Search Users API...');

    try {
      final users = await _messagingService.searchUsers('');

      _addLog('✅ Found ${users.length} users');
      if (users.isNotEmpty) {
        _addLog('👤 Sample user: ${users.first.name} (ID: ${users.first.id})');
        _addLog('👤 Another user: ${users.last.name} (ID: ${users.last.id})');
      }
    } catch (e) {
      _addLog('❌ Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _testWebSocket() async {
    _addLog('🔌 Testing WebSocket connection...');
    _addLog('⚠️ WebSocket test requires connection setup');
  }

  Future<void> _testDirectApi() async {
    setState(() => _isLoading = true);
    _addLog('🔧 Testing direct API endpoint...');

    try {
      final response = await http.get(
        Uri.parse('${BaseUrl.baseUrl}/api/messaging/test-conversations/'),
        headers: {
          'Content-Type': 'application/json',
          if (_authToken != null) 'Authorization': 'Token $_authToken',
        },
      );

      _addLog('📡 Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _addLog('👤 User: ${data['username']} (ID: ${data['user_id']})');
        _addLog('📊 Conversations: ${data['conversations_count']}');

        final List<dynamic> conversations = data['conversations'];
        for (var i = 0; i < conversations.length; i++) {
          final conv = conversations[i];
          _addLog('  ${i + 1}. Type: ${conv['conversation_type']}');
          _addLog('     ID (UUID): ${conv['id']}');
          _addLog('     Has Private Chat: ${conv['has_private_chat']}');
          _addLog('     Has Group: ${conv['has_group']}');
          _addLog('     Participants: ${conv['participants'].length}');

          if (conv['has_private_chat']) {
            _addLog(
                '     Private Chat ID (numeric): ${conv['private_chat']['id']}');
            _addLog('     User1: ${conv['private_chat']['user1_id']}');
            _addLog('     User2: ${conv['private_chat']['user2_id']}');
          }

          _addLog('     ---');
        }
      } else {
        _addLog('❌ Error: ${response.body}');
      }
    } catch (e) {
      _addLog('❌ Exception: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _testRawApiResponse() async {
    setState(() => _isLoading = true);
    _addLog('📡 Testing RAW API response...');

    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:8080/api/messaging/conversations/'),
        headers: {
          'Content-Type': 'application/json',
          if (_authToken != null) 'Authorization': 'Token $_authToken',
        },
      );

      _addLog('✅ Status: ${response.statusCode}');
      _addLog('📄 Response length: ${response.body.length} bytes');

      // Show first 500 characters of response
      if (response.body.length > 500) {
        _addLog('📝 First 500 chars:');
        _addLog(response.body.substring(0, 500));
        _addLog('...');
      } else {
        _addLog('📝 Full response:');
        _addLog(response.body);
      }

      // Try to parse as JSON
      try {
        final data = jsonDecode(response.body);
        _addLog('✅ JSON parsed successfully');
        _addLog('📊 Data type: ${data.runtimeType}');

        if (data is List) {
          _addLog('📋 It\'s a List with ${data.length} items');
          if (data.isNotEmpty) {
            _addLog('🔍 First item structure:');
            _logJsonStructure(data[0]);
          }
        } else if (data is Map) {
          _addLog('📋 It\'s a Map with keys: ${data.keys}');
        }
      } catch (e) {
        _addLog('❌ JSON parse error: $e');
      }
    } catch (e) {
      _addLog('❌ HTTP error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _testApiEndpoints() async {
    setState(() => _isLoading = true);
    _addLog('🌐 Testing API endpoints directly...');

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      // Test conversations endpoint
      final convResponse = await _makeRequest(
          'http://10.0.2.2:8080/api/messaging/conversations/');
      _addLog('📡 Conversations endpoint: ${convResponse.statusCode}');

      if (convResponse.statusCode == 200) {
        final data = jsonDecode(convResponse.body);
        _addLog(
            '📊 Response has ${data is List ? data.length : "unknown"} items');

        if (data is List && data.isNotEmpty) {
          _addLog('📄 First item structure:');
          _logJsonStructure(data[0]);
        }
      }

      // Test debug endpoint
      final debugResponse = await _makeRequest(
          'http://10.0.2.2:8080/api/messaging/debug-conversations/');
      _addLog('🐛 Debug endpoint: ${debugResponse.statusCode}');
    } catch (e) {
      _addLog('❌ API test error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<http.Response> _makeRequest(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    return await http.get(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
    );
  }

  void _logJsonStructure(dynamic json) {
    if (json is Map) {
      json.forEach((key, value) {
        _addLog('    $key: $value (${value.runtimeType})');
      });
    }
  }

  Future<void> _checkAuthentication() async {
    _addLog('🔐 Checking authentication...');

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final userId = prefs.getString('user_id');
    final username = prefs.getString('username');
    final firstName = prefs.getString('first_name');

    _addLog(
        '🔑 Token: ${token != null ? "Present (${token.substring(0, 10)}...)" : "NULL"}');
    _addLog('👤 User ID from prefs: $userId');
    _addLog('👤 Username from prefs: $username');
    _addLog('👤 First name from prefs: $firstName');

    // Test if token is valid by making a simple request
    if (token != null) {
      try {
        final response = await http.get(
          Uri.parse('http://10.0.2.2:8080/api/auth/user/'),
          headers: {'Authorization': 'Token $token'},
        );

        _addLog('✅ Auth test status: ${response.statusCode}');
        if (response.statusCode == 200) {
          final userData = jsonDecode(response.body);
          _addLog(
              '✅ Authenticated as: ${userData['username']} (ID: ${userData['id']})');
        }
      } catch (e) {
        _addLog('❌ Auth test error: $e');
      }
    }
  }

  Future<void> _dumpSharedPreferences() async {
    _addLog('💾 Dumping SharedPreferences...');

    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();

    _addLog('📋 Found ${keys.length} keys:');
    for (var key in keys) {
      final value = prefs.get(key);
      _addLog('  $key: $value');
    }
  }

  Future<void> _testStartPrivateChat() async {
    setState(() => _isLoading = true);
    _addLog('💬 Testing: Start Private Chat...');

    // First, get a user to chat with
    try {
      final users = await _messagingService.searchUsers('');
      if (users.isEmpty) {
        _addLog('❌ No users found to test with');
        return;
      }

      // Try with the first user that's not the current user
      final testUser = users.firstWhere(
        (user) => user.id != _currentUserId,
        orElse: () => users.first,
      );

      _addLog('🤝 Starting chat with: ${testUser.name} (ID: ${testUser.id})');

      final chat = await _messagingService.startPrivateChat(testUser.id);

      if (chat != null) {
        _addLog('✅ Chat created successfully!');
        _addLog('   Chat ID: ${chat.id}');
        _addLog('   Chat Name: ${chat.name}');
        _addLog('   Chat Type: ${chat.type}');
      } else {
        _addLog('❌ Failed to create chat');
      }
    } catch (e) {
      _addLog('❌ Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _clearLogs() {
    setState(() {
      _logs.clear();
    });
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
        title: const Text('Messaging Debug'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _clearLogs,
            tooltip: 'Clear Logs',
          ),
        ],
      ),
      body: Column(
        children: [
          // Control buttons
          Container(
            padding: const EdgeInsets.all(8),
            color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _testGetConversations,
                  icon: const Icon(Icons.chat, size: 16),
                  label: const Text('Get Chats'),
                ),
                ElevatedButton.icon(
                  onPressed: _testSearchUsers,
                  icon: const Icon(Icons.people, size: 16),
                  label: const Text('Search Users'),
                ),
                ElevatedButton.icon(
                  onPressed: _testStartPrivateChat,
                  icon: const Icon(Icons.message, size: 16),
                  label: const Text('Start Chat'),
                ),
                ElevatedButton.icon(
                  onPressed: _testApiEndpoints,
                  icon: const Icon(Icons.api, size: 16),
                  label: const Text('Test API'),
                ),
                // In the Wrap widget with buttons, add:
                ElevatedButton.icon(
                  onPressed: _testRawApiResponse,
                  icon: const Icon(Icons.code, size: 16),
                  label: const Text('Raw API'),
                ),
                SwitchListTile(
                  title: const Text('Show Raw JSON'),
                  value: _showRawJson,
                  onChanged: (value) => setState(() => _showRawJson = value),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),

          // Stats
          if (_conversations.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              color: isDark ? Colors.grey[900] : Colors.grey[100],
              child: Row(
                children: [
                  _buildStat(
                      'Total', _conversations.length.toString(), Colors.blue),
                  const SizedBox(width: 16),
                  _buildStat(
                      'Private',
                      _conversations
                          .where((c) => c.type == ChatType.private)
                          .length
                          .toString(),
                      Colors.green),
                  const SizedBox(width: 16),
                  _buildStat(
                      'Groups',
                      _conversations
                          .where((c) => c.type == ChatType.group)
                          .length
                          .toString(),
                      Colors.orange),
                  const SizedBox(width: 16),
                  _buildStat(
                      'Unread',
                      _conversations
                          .fold<int>(
                            0,
                            (sum, chat) => sum + chat.unreadCount,
                          )
                          .toString(),
                      Colors.red),
                ],
              ),
            ),

          // Logs
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    reverse: true,
                    itemCount: _logs.length,
                    itemBuilder: (context, index) {
                      final log = _logs[_logs.length - 1 - index];
                      final isError = log.contains('❌');
                      final isWarning = log.contains('⚠️');
                      final isSuccess = log.contains('✅');

                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: isDark
                                  ? Colors.grey[800]!
                                  : Colors.grey[200]!,
                            ),
                          ),
                        ),
                        child: SelectableText(
                          log,
                          style: TextStyle(
                            fontSize: 12,
                            fontFamily: 'Monospace',
                            color: isError
                                ? Colors.red
                                : isWarning
                                    ? Colors.orange
                                    : isSuccess
                                        ? Colors.green
                                        : (isDark
                                            ? Colors.grey[300]
                                            : Colors.grey[700]),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Raw JSON view (if enabled)
          if (_showRawJson && _conversations.isNotEmpty)
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(8),
                color: isDark ? Colors.black : Colors.grey[50],
                child: ListView(
                  children: [
                    const Text(
                      'Raw Conversation Data:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      _conversations.map((c) => c.toJson()).toString(),
                      style: TextStyle(
                        fontFamily: 'Monospace',
                        fontSize: 10,
                        color: isDark ? Colors.grey[300] : Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}
