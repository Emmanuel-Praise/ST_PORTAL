// lib/student/screens/messages/data/user_data.dart
import 'package:flutter/material.dart';

class User {
  final String id;
  final String name;
  final String identifier; // Generic identifier field for all users
  final String userType; // 'student', 'dean', 'teacher', 'staff'
  final String status;
  final Color? avatarColor;
  final String? avatarUrl;
  final bool isOnline;
  final String? firstName;
  final String? lastName;
  final String? username;
  final String? email;
  final String? role;
  final String? matricNumber;
  final String? deanId;
  final String? staffId;
  final bool isAdmin;


  User({
    required this.id,
    required this.name,
    required this.identifier,
    this.userType = 'student',
    this.status = '',
    this.avatarColor,
    this.avatarUrl,
    this.isOnline = false,
    this.firstName,
    this.lastName,
    this.username,
    this.email,
    this.role,
    this.matricNumber,
    this.deanId,
    this.staffId,
    this.isAdmin = false,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    print('👤 Creating User from JSON: $json');

    String getId() {
      final id = json['id'];
      if (id == null) return '0';
      return id.toString();
    }

    bool parseIsAdmin() {
      if (json['is_admin'] != null) {
        return json['is_admin'] == true;
      }
      // Check identifier for admin badge
      if (json['identifier']?.toString().contains('👑') == true) {
        return true;
      }
      return false;
    }

    String getName() {
      if (json['full_name'] != null &&
          json['full_name'].toString().trim().isNotEmpty) {
        return json['full_name'].toString().trim();
      }

      final firstName = json['first_name']?.toString() ?? '';
      final lastName = json['last_name']?.toString() ?? '';

      if (firstName.isNotEmpty && lastName.isNotEmpty) {
        return '$firstName $lastName'.trim();
      } else if (firstName.isNotEmpty) {
        return firstName.trim();
      } else if (lastName.isNotEmpty) {
        return lastName.trim();
      }

      if (json['name'] != null && json['name'].toString().trim().isNotEmpty) {
        return json['name'].toString().trim();
      }

      return json['username']?.toString().trim() ?? 'Unknown User';
    }

    String getUserType() {
      return json['user_type']?.toString() ?? 'student';
    }

    String getIdentifier() {
      // Try the new 'identifier' field first
      if (json['identifier'] != null &&
          json['identifier'].toString().trim().isNotEmpty) {
        return json['identifier'].toString().trim();
      }

      // Fallback to type-specific fields
      final userType = getUserType();

      if (userType == 'student') {
        return json['matric']?.toString() ??
            json['matric_number']?.toString() ??
            json['matricule']?.toString() ??
            '';
      } else if (userType == 'dean') {
        return json['dean_id']?.toString() ?? '';
      } else if (userType == 'teacher' || userType == 'staff') {
        return json['staff_id']?.toString() ?? '';
      }

      return '';
    }

    return User(
      id: getId(),
      name: getName(),
      identifier: getIdentifier(),
      userType: getUserType(),
      status: (json['status'] ?? '').toString(),
      avatarColor: Colors.blue,
      avatarUrl: json['avatar_url']?.toString() ??
          json['avatar']?.toString() ??
          json['profile_picture']?.toString(),
      isOnline: json['is_online'] == true,
      firstName: json['first_name']?.toString(),
      lastName: json['last_name']?.toString(),
      username: json['username']?.toString(),
      email: json['email']?.toString(),
      role: json['role']?.toString() ?? getUserType(),
      matricNumber: json['matric']?.toString(),
      deanId: json['dean_id']?.toString(),
      staffId: json['staff_id']?.toString(),
      isAdmin: parseIsAdmin(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'identifier': identifier,
      'user_type': userType,
      'status': status,
      'avatar_url': avatarUrl,
      'is_online': isOnline,
      'first_name': firstName,
      'last_name': lastName,
      'username': username,
      'email': email,
      'role': role,
      'matric_number': matricNumber,
      'dean_id': deanId,
      'staff_id': staffId,
    };
  }

  @override
  String toString() {
    return 'User(id: $id, name: $name, type: $userType, identifier: $identifier)';
  }
}

class Message {
  final String id;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final bool isRead;
  final MessageType type;
  final String? fileUrl;
  final int? fileSize;
  final String? senderName;
  final String? conversationId;
  final DateTime? deliveredAt;
  final DateTime? readAt;
  final bool isMe;
  final MessageStatus status;
  final bool? isDelivered;

  Message({
    required this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
    this.isRead = false,
    this.type = MessageType.text,
    this.fileUrl,
    this.fileSize,
    this.senderName,
    this.conversationId,
    this.deliveredAt,
    this.readAt,
    this.isMe = false,
    this.status = MessageStatus.sent,
    this.isDelivered,
  });

  MessageStatus get messageStatus {
    if (isRead) return MessageStatus.read;
    if (deliveredAt != null) return MessageStatus.delivered;
    return MessageStatus.sent;
  }

  factory Message.fromJson(Map<String, dynamic> json) {
    print('📨 Creating Message from JSON: $json');

    // Parse ID
    String parseId() {
      final id = json['id'];
      if (id == null) return 'temp_${DateTime.now().millisecondsSinceEpoch}';
      return id.toString();
    }

    // Parse sender ID
    String parseSenderId() {
      // Try from sender object first
      if (json['sender'] != null && json['sender'] is Map) {
        final sender = json['sender'] as Map;
        if (sender['id'] != null) {
          return sender['id'].toString();
        }
      }

      // Try direct sender_id field
      if (json['sender_id'] != null) {
        return json['sender_id'].toString();
      }

      return '0';
    }

    // Parse text/content
    String parseText() {
      return json['content']?.toString() ?? json['text']?.toString() ?? '';
    }

    // Parse timestamp
    DateTime parseTimestamp() {
      dynamic timestamp = json['timestamp'] ?? json['created_at'];

      if (timestamp is String) {
        final parsed = DateTime.tryParse(timestamp);
        if (parsed != null) return parsed.toLocal();
      } else if (timestamp is int) {
        return DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal();
      }

      return DateTime.now();
    }

    // Parse sender name
    String? parseSenderName() {
      if (json['sender'] != null && json['sender'] is Map) {
        final sender = json['sender'] as Map;
        final firstName = sender['first_name']?.toString();
        final lastName = sender['last_name']?.toString();

        if (firstName != null && lastName != null) {
          return '$firstName $lastName';
        } else if (firstName != null) {
          return firstName;
        } else if (lastName != null) {
          return lastName;
        } else if (sender['username'] != null) {
          return sender['username'].toString();
        }
      }
      return null;
    }

    // Parse message type
    MessageType parseMessageType() {
      final typeStr = json['message_type']?.toString().toLowerCase();
      if (typeStr == 'image') {
        return MessageType.image;
      } else if (typeStr == 'file') {
        return MessageType.file;
      }
      return MessageType.text;
    }

    bool parseIsRead() {
      if (json['is_read'] != null) {
        return json['is_read'] == true;
      }

      if (json['read_receipts'] is List &&
          (json['read_receipts'] as List).isNotEmpty) {
        return false;
      }

      return false;
    }

    bool parseIsDelivered() {
      if (json['is_delivered'] != null) {
        return json['is_delivered'] == true;
      }
      if (json['delivered_at'] != null) {
        return true;
      }
      return false;
    }

    DateTime? parseDeliveredAt() {
      if (json['delivered_at'] is String) {
        return DateTime.tryParse(json['delivered_at']);
      }
      return null;
    }

    DateTime? parseReadAt() {
      if (json['read_at'] is String) {
        return DateTime.tryParse(json['read_at']);
      }
      return null;
    }

    String? parseConversationId() {
      if (json['conversation'] != null) {
        return json['conversation'].toString();
      }
      if (json['conversation_id'] != null) {
        return json['conversation_id'].toString();
      }
      return null;
    }

    MessageStatus parseStatus() {
      if (json['is_read'] == true) {
        return MessageStatus.read;
      }
      if (json['delivered_at'] != null) {
        return MessageStatus.delivered;
      }
      return MessageStatus.sent;
    }

    return Message(
      id: parseId(),
      senderId: parseSenderId(),
      text: parseText(),
      timestamp: parseTimestamp(),
      isRead: parseIsRead(),
      type: parseMessageType(),
      fileUrl: json['file_url']?.toString() ?? json['file']?.toString(),
      fileSize: json['file_size'] is int ? json['file_size'] : null,
      senderName: parseSenderName(),
      conversationId: parseConversationId(),
      deliveredAt: parseDeliveredAt(),
      readAt: parseReadAt(),
      isMe: false, // This will be set later when we know the current user
      status: parseStatus(),
      isDelivered: parseIsDelivered(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sender_id': senderId,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'is_read': isRead,
      'message_type': type.toString().split('.').last,
      'file_url': fileUrl,
      'file_size': fileSize,
      'sender_name': senderName,
      'conversation_id': conversationId,
      'delivered_at': deliveredAt?.toIso8601String(),
      'read_at': readAt?.toIso8601String(),
      'is_me': isMe,
    };
  }

  Message copyWith({
    String? id,
    String? senderId,
    String? text,
    DateTime? timestamp,
    bool? isRead,
    MessageType? type,
    String? fileUrl,
    int? fileSize,
    String? senderName,
    String? conversationId,
    DateTime? deliveredAt,
    DateTime? readAt,
    bool? isMe,
    MessageStatus? status,
    bool? isDelivered,
  }) {
    return Message(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      type: type ?? this.type,
      fileUrl: fileUrl ?? this.fileUrl,
      fileSize: fileSize ?? this.fileSize,
      senderName: senderName ?? this.senderName,
      conversationId: conversationId ?? this.conversationId,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      readAt: readAt ?? this.readAt,
      isMe: isMe ?? this.isMe,
      status: status ?? this.status,
      isDelivered: isDelivered ?? this.isDelivered,
    );
  }

  @override
  String toString() {
    return 'Message(id: $id, sender: $senderId, text: $text, isRead: $isRead)';
  }
}

enum MessageType { text, image, file }

enum MessageStatus {
  sent, // Single grey tick
  delivered, // Double grey ticks
  read, // Double blue ticks
}
