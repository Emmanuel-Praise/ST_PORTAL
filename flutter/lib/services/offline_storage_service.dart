// lib/services/offline_storage_service.dart
import 'package:catuc/student/screens/messages/data/user_data.dart';
import 'package:hive/hive.dart';
// import 'package:catuc/student/screens/messages/data/message_data.dart';

class OfflineStorageService {
  static const String _pendingMessagesBox = 'pending_messages';
  static const String _cachedMessagesBox = 'cached_messages';
  
  static Future<void> init() async {
    await Hive.openBox<Map<String, dynamic>>(_pendingMessagesBox);
    await Hive.openBox<Map<String, dynamic>>(_cachedMessagesBox);
  }
  
  // Store pending messages (messages to be sent when online)
  static Future<void> storePendingMessage({
    required String conversationId,
    required String content,
    required String messageType,
    String? filePath,
  }) async {
    final box = Hive.box<Map<String, dynamic>>(_pendingMessagesBox);
    
    final message = {
      'id': 'pending_${DateTime.now().millisecondsSinceEpoch}',
      'conversation_id': conversationId,
      'content': content,
      'message_type': messageType,
      'file_path': filePath,
      'created_at': DateTime.now().toIso8601String(),
      'is_pending': true,
    };
    
    await box.add(message);
  }
  
  // Get all pending messages
  static List<Map<String, dynamic>> getPendingMessages() {
    final box = Hive.box<Map<String, dynamic>>(_pendingMessagesBox);
    return box.values.toList();
  }
  
  // Remove pending message
  static Future<void> removePendingMessage(String messageId) async {
    final box = Hive.box<Map<String, dynamic>>(_pendingMessagesBox);
    
    for (var i = 0; i < box.length; i++) {
      final message = box.getAt(i);
      if (message != null && message['id'] == messageId) {
        await box.deleteAt(i);
        break;
      }
    }
  }
  
  // Cache messages for offline viewing
  static Future<void> cacheMessages(String conversationId, List<Message> messages) async {
    final box = Hive.box<Map<String, dynamic>>(_cachedMessagesBox);
    
    final cacheKey = 'messages_$conversationId';
    final messagesJson = messages.map((msg) => msg.toJson()).toList();
    
    await box.put(cacheKey, {
      'conversation_id': conversationId,
      'messages': messagesJson,
      'cached_at': DateTime.now().toIso8601String(),
    });
  }
  
  // Get cached messages
  static List<Message> getCachedMessages(String conversationId) {
    final box = Hive.box<Map<String, dynamic>>(_cachedMessagesBox);
    final cacheKey = 'messages_$conversationId';
    
    final cache = box.get(cacheKey);
    if (cache != null && cache['messages'] is List) {
      final messagesJson = cache['messages'] as List;
      return messagesJson.map((json) => Message.fromJson(json)).toList();
    }
    
    return [];
  }
  
  // Clear all cached data
  static Future<void> clearAll() async {
    await Hive.box<Map<String, dynamic>>(_pendingMessagesBox).clear();
    await Hive.box<Map<String, dynamic>>(_cachedMessagesBox).clear();
  }
  
  // Check if there are pending messages
  static bool hasPendingMessages() {
    final box = Hive.box<Map<String, dynamic>>(_pendingMessagesBox);
    return box.isNotEmpty;
  }
}