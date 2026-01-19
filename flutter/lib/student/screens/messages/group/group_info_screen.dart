// lib/student/screens/messages/group/group_info_screen.dart - COMPLETE & CORRECTED

import 'package:catuc/base_url/base_url.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/student/screens/messages/data/chat_data.dart';
import 'package:catuc/services/messaging_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:catuc/student/screens/messages/data/user_data.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class GroupInfoScreen extends StatefulWidget {
  final Chat chat;
  final bool isCourseGroup;

  const GroupInfoScreen({
    super.key,
    required this.chat,
    this.isCourseGroup = false,
  });

  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  final MessagingService _messagingService = MessagingService();
  final ImagePicker _imagePicker = ImagePicker();

  bool _isLoading = true;
  String? _currentUserId;
  bool _isAdmin = false;
  List<User> _members = [];
  List<User> _availableContacts = [];
  late TextEditingController _groupNameController;
  late TextEditingController _groupDescriptionController;
  File? _selectedImage;
  bool _isEditing = false;
  bool _showAddMemberSection = false;
  bool _isPublic = false;
  bool _allowJoinByCode = true;

  // Base URL for API calls
  final String _baseUrl = '${BaseUrl.baseUrl}/api/messaging';

  @override
  void initState() {
    super.initState();
    _initialize();
  }

Future<void> _initialize() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    _currentUserId = prefs.getString('user_id');

    await _messagingService.initialize();

    // Load members from backend
    await _loadMembers();

    // Load contacts from private chats
    await _loadContactsFromChats();

    // Load group privacy settings
    await _loadGroupPrivacySettings();

    // Initialize controllers
    _groupNameController = TextEditingController(text: widget.chat.name);
    _groupDescriptionController =
        TextEditingController(text: widget.chat.description ?? '');

    setState(() => _isLoading = false);
  } catch (e) {
    print('Error initializing group info: $e');
    setState(() => _isLoading = false);
  }
}

Future<void> _loadGroupPrivacySettings() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null) {
      print('❌ No auth token found');
      return;
    }

    // Get group details
    final response = await http.get(
      Uri.parse('$_baseUrl/groups/${widget.chat.id}/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Token $token',
      },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      print('✅ Group privacy settings: $data');
      
      setState(() {
        _isPublic = data['is_public'] == true;
        _allowJoinByCode = data['allow_join_by_code'] == true;
      });
      
      print('🔒 Group privacy - Public: $_isPublic, Allow join by code: $_allowJoinByCode');
    } else {
      print('❌ Failed to load group privacy settings: ${response.statusCode}');
    }
  } catch (e) {
    print('❌ Error loading group privacy settings: $e');
  }
}

Future<void> _updateGroupPrivacy() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Authentication error'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    print('🔒 Updating group privacy for: ${widget.chat.id}');
    print('🔒 New settings - Public: $_isPublic, Allow join by code: $_allowJoinByCode');

    // Try to update group privacy
    final response = await http.patch(
      Uri.parse('$_baseUrl/groups/${widget.chat.id}/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Token $token',
      },
      body: json.encode({
        'is_public': _isPublic,
        'allow_join_by_code': _allowJoinByCode,
      }),
    );

    print('📡 Privacy update response: ${response.statusCode}');
    print('📡 Response body: ${response.body}');

    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Group privacy settings updated'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update privacy: ${response.body}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } catch (e) {
    print('❌ Error updating group privacy: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error: $e'),
        backgroundColor: Colors.red,
      ),
    );
  }
}

  Future<void> _loadMembers() async {
    try {
      print('📥 Loading members for group conversation: ${widget.chat.id}');

      // First, get the token for API calls
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        print('❌ No auth token found');
        return;
      }

      // Try to get group participants with admin info
      final response = await http.get(
        Uri.parse('$_baseUrl/groups/${widget.chat.id}/participants/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Group participants data received: $data');

        // Extract participants from response
        final participants = data['participants'] as List? ?? [];
        final List<User> actualMembers = [];
        bool foundCurrentUser = false;

        for (final participant in participants) {
          if (participant['user'] != null) {
            final userData = participant['user'];
            final isAdmin = participant['is_admin'] == true;

            print('👤 Participant user data: $userData, isAdmin: $isAdmin');

            // Create User object with admin status
            final user = User(
              id: userData['id']?.toString() ?? '0',
              name: _getUserName(userData),
              identifier: _getUserIdentifier(userData),
              userType: userData['user_type']?.toString() ??
                  userData['role']?.toString() ??
                  'student',
              status: '',
              avatarColor: Colors.blue,
              avatarUrl: userData['profile_picture']?.toString(),
              isOnline: userData['is_online'] == true,
              firstName: userData['first_name']?.toString(),
              lastName: userData['last_name']?.toString(),
              username: userData['username']?.toString(),
              email: userData['email']?.toString(),
              role: userData['role']?.toString(),
              matricNumber: userData['matric']?.toString(),
              deanId: userData['dean_id']?.toString(),
              staffId: userData['staff_id']?.toString(),
              isAdmin: isAdmin, // Set the admin status
            );

            // Check if this is the current user
            if (user.id == _currentUserId) {
              foundCurrentUser = true;
              // Update admin status
              _isAdmin = isAdmin;
              print('👑 Current user admin status: $_isAdmin');
            }

            actualMembers.add(user);
            print(
                '✅ Added member: ${user.name} (ID: ${user.id}, Admin: $isAdmin)');
          }
        }

        setState(() {
          _members = actualMembers;
        });

        print('✅ Successfully loaded ${_members.length} members from API');
        print('👑 Current user is admin: $_isAdmin');
      } else {
        print('❌ Failed to load participants: ${response.statusCode}');
        print('❌ Response: ${response.body}');
        // Fallback to conversation endpoint
        await _loadMembersFallback();
      }
    } catch (e) {
      print('❌ Error loading members: $e');
      await _loadMembersFallback();
    }
  }

  // Helper method to get user name
  String _getUserName(Map<String, dynamic> userData) {
    if (userData['full_name'] != null &&
        userData['full_name'].toString().trim().isNotEmpty) {
      return userData['full_name'].toString().trim();
    }

    final firstName = userData['first_name']?.toString() ?? '';
    final lastName = userData['last_name']?.toString() ?? '';

    if (firstName.isNotEmpty && lastName.isNotEmpty) {
      return '$firstName $lastName'.trim();
    } else if (firstName.isNotEmpty) {
      return firstName.trim();
    } else if (lastName.isNotEmpty) {
      return lastName.trim();
    }

    return userData['username']?.toString().trim() ?? 'Unknown User';
  }

  // Helper method to get user identifier
  String _getUserIdentifier(Map<String, dynamic> userData) {
    final userType = userData['user_type']?.toString() ??
        userData['role']?.toString() ??
        'student';

    if (userType == 'student' && userData['matric'] != null) {
      return userData['matric'].toString();
    } else if (userType == 'dean' && userData['dean_id'] != null) {
      return userData['dean_id'].toString();
    } else if ((userType == 'teacher' || userType == 'staff') &&
        userData['staff_id'] != null) {
      return userData['staff_id'].toString();
    }

    return '';
  }

  Future<void> _loadMembersFallback() async {
    try {
      print('🔄 Using fallback method to load members');

      // Get all users to search for participants
      final allUsers = await _messagingService.searchUsers('');
      final List<User> actualMembers = [];

      // Convert participant IDs to User objects
      for (final participantId in widget.chat.participants) {
        final user = allUsers.firstWhere(
          (u) => u.id == participantId,
          orElse: () {
            print('⚠️ User not found for ID: $participantId');
            // Create a placeholder user
            return User(
              id: participantId,
              name: 'User $participantId',
              identifier: '',
              userType: 'student',
              isAdmin: false, // Default to not admin in fallback
            );
          },
        );
        actualMembers.add(user);
      }

      // Check if current user is admin (first member)
      if (actualMembers.isNotEmpty) {
        _isAdmin = actualMembers.first.id == _currentUserId;
      }

      setState(() {
        _members = actualMembers;
      });

      print('✅ Loaded ${_members.length} members from fallback');
    } catch (e) {
      print('❌ Error in fallback loading: $e');
      // Create dummy members as last resort
      _createDummyMembers();
    }
  }

  void _createDummyMembers() {
    final List<User> dummyMembers = [];

    for (var i = 0; i < widget.chat.participants.length; i++) {
      final participantId = widget.chat.participants[i];
      dummyMembers.add(User(
        id: participantId,
        name: 'User ${i + 1}',
        identifier: i == 0 ? 'You' : 'Member ${i + 1}',
        userType: 'student',
        isAdmin: i == 0, // First user is admin
      ));
    }

    setState(() {
      _members = dummyMembers;
    });

    // Set admin status for current user if they're the first member
    if (_members.isNotEmpty && _members.first.id == _currentUserId) {
      _isAdmin = true;
    }

    print('⚠️ Created ${dummyMembers.length} dummy members');
  }

  Future<void> _loadContactsFromChats() async {
    try {
      // Get all conversations
      final conversations = await _messagingService.getUserConversations();

      // Filter only private chats
      final privateChats =
          conversations.where((chat) => chat.type == ChatType.private).toList();

      // Get all users to find contact details
      final allUsers = await _messagingService.searchUsers('');

      // Extract unique contact IDs from private chats
      final Set<String> contactIds = {};
      for (final chat in privateChats) {
        for (final participantId in chat.participants) {
          if (participantId != _currentUserId) {
            contactIds.add(participantId);
          }
        }
      }

      // Find User objects for these contact IDs
      final List<User> contacts = [];
      for (final userId in contactIds) {
        final user = allUsers.firstWhere(
          (u) => u.id == userId,
          orElse: () => User(
            id: userId,
            name: 'Contact $userId',
            identifier: '',
            userType: 'student',
            isAdmin: false,
          ),
        );
        contacts.add(user);
      }

      setState(() {
        _availableContacts = contacts;
      });

      print('✅ Loaded ${contacts.length} contacts from private chats');
    } catch (e) {
      print('❌ Error loading contacts: $e');
      setState(() {
        _availableContacts = [];
      });
    }
  }

  Future<void> _startEditing() async {
    setState(() {
      _isEditing = true;
    });
  }

  Future<void> _saveGroupInfo() async {
    final newName = _groupNameController.text.trim();
    final newDescription = _groupDescriptionController.text.trim();

    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Group name cannot be empty'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      // Get auth token
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Authentication error'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      print('📤 Updating group info for: ${widget.chat.id}');
      print('📤 New name: $newName, description: $newDescription');

      // Try to update group info
      final response = await http.patch(
        Uri.parse('$_baseUrl/groups/${widget.chat.id}/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({
          'name': newName,
          'description': newDescription,
        }),
      );

      print('📡 Response status: ${response.statusCode}');
      print('📡 Response body: ${response.body}');

      if (response.statusCode == 200) {
        print('✅ Group info updated successfully');

        // Create updated chat object using copyWith method
        final updatedChat = widget.chat.copyWith(
          name: newName,
          description: newDescription,
        );

        setState(() {
          _isEditing = false;
          // Update controllers with new values
          _groupNameController.text = newName;
          _groupDescriptionController.text = newDescription;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Group info updated successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 1),
          ),
        );

        // Wait a bit for user to see the success message
        await Future.delayed(const Duration(milliseconds: 1200));

        // Navigate back with the updated chat
        if (mounted) {
          Navigator.pop(context, updatedChat);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update: ${response.body}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('❌ Error updating group info: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _pickImage() async {
    final pickedFile =
        await _imagePicker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });

      // Upload image to server
      await _uploadGroupAvatar(pickedFile);
    }
  }

  Future<void> _uploadGroupAvatar(XFile imageFile) async {
    try {
      // Get auth token
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Authentication error'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      print('📤 Uploading group avatar for: ${widget.chat.id}');

      // Create multipart request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/groups/${widget.chat.id}/update_avatar/'),
      );

      request.headers['Authorization'] = 'Token $token';

      // Add image file
      request.files.add(await http.MultipartFile.fromPath(
        'avatar',
        imageFile.path,
      ));

      // Send request
      final response = await request.send();
      final responseData = await response.stream.bytesToString();

      print('📡 Avatar upload response: ${response.statusCode}');
      print('📡 Response body: $responseData');

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Group photo updated successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update photo: $responseData'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('❌ Error uploading group avatar: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _copyGroupCode(BuildContext context) async {
    final code = widget.chat.groupCode;
    if (code != null && code.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: code));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Group code copied: $code'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _leaveGroup() async {
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Group'),
        content: Text('Are you sure you want to leave "${widget.chat.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Leave',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('auth_token');

        if (token == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Authentication error'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        // Use the new leave endpoint
        final response = await http.post(
          Uri.parse('$_baseUrl/conversations/${widget.chat.id}/leave/'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Token $token',
          },
        );

        print('📡 Leave group response: ${response.statusCode}');
        print('📡 Response body: ${response.body}');

        if (response.statusCode == 200) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You have left the group'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );

          Navigator.pop(context); // Close group info
          Navigator.pop(context); // Close chat screen
        } else {
          final errorData = json.decode(response.body);
          final errorMessage = errorData['error'] ?? 'Failed to leave group';
          throw Exception(errorMessage);
        }
      } catch (e) {
        print('❌ Error leaving group: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteGroup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Group'),
        content: const Text(
            'Are you sure you want to delete this group? This action cannot be undone.'),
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

    if (confirmed == true) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('auth_token');

        final response = await http.delete(
          Uri.parse('$_baseUrl/groups/${widget.chat.id}/'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Token $token',
          },
        );

        if (response.statusCode == 204) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Group deleted successfully'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );

          Navigator.pop(context); // Close group info
          Navigator.pop(context); // Close chat screen
        }
      } catch (e) {
        print('❌ Error deleting group: $e');
      }
    }
  }

  Future<void> _removeMember(User member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text(
            'Are you sure you want to remove ${member.name} from the group?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Remove',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('auth_token');

        if (token == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Authentication error'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        // Use the new remove participant endpoint
        final response = await http.delete(
          Uri.parse(
              '$_baseUrl/conversations/${widget.chat.id}/participants/${member.id}/remove/'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Token $token',
          },
        );

        print('📡 Remove member response: ${response.statusCode}');
        print('📡 Response body: ${response.body}');

        if (response.statusCode == 200) {
          // Remove locally
          setState(() {
            _members.removeWhere((m) => m.id == member.id);
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${member.name} removed from group'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          final errorData = json.decode(response.body);
          final errorMessage = errorData['error'] ?? 'Failed to remove member';
          throw Exception(errorMessage);
        }
      } catch (e) {
        print('❌ Error removing member: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _toggleAddMemberSection() {
    setState(() {
      _showAddMemberSection = !_showAddMemberSection;
    });
  }

  Future<void> _addSelectedMembers(List<User> selectedMembers) async {
    if (selectedMembers.isEmpty) return;

    // Filter out members already in the group
    final newMembers = selectedMembers
        .where((contact) => !_members.any((member) => member.id == contact.id))
        .toList();

    if (newMembers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selected members are already in the group'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      // Convert member IDs to integers
      final List<int> memberIds =
          newMembers.map((user) => int.parse(user.id)).toList();

      // Call API to add members
      final response = await http.post(
        Uri.parse('$_baseUrl/groups/${widget.chat.id}/add_members/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({
          'member_ids': memberIds,
        }),
      );

      if (response.statusCode == 200) {
        // Add locally
        setState(() {
          _members.addAll(newMembers);
          _showAddMemberSection = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added ${newMembers.length} member(s) to group'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw Exception('Failed to add members: ${response.body}');
      }
    } catch (e) {
      print('❌ Error adding members: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error adding members: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildAddMemberSection(bool isDark) {
    // Filter contacts who are not already in the group
    final availableContacts = _availableContacts
        .where((contact) => !_members.any((member) => member.id == contact.id))
        .toList();

    final List<User> selectedContacts = [];

    return StatefulBuilder(
      builder: (context, setState) {
        return Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[900] : Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.person_add, color: Colors.blue),
                    const SizedBox(width: 8),
                    Text(
                      'Add Members',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: _toggleAddMemberSection,
                    ),
                  ],
                ),
              ),

              // Contacts list
              if (availableContacts.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'No contacts available to add',
                    style: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 300,
                  child: ListView.builder(
                    itemCount: availableContacts.length,
                    itemBuilder: (context, index) {
                      final contact = availableContacts[index];
                      final isSelected = selectedContacts.contains(contact);

                      return CheckboxListTile(
                        value: isSelected,
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              selectedContacts.add(contact);
                            } else {
                              selectedContacts.remove(contact);
                            }
                          });
                        },
                        title: Text(contact.name),
                        subtitle: contact.identifier.isNotEmpty
                            ? Text(contact.identifier)
                            : null,
                        secondary: CircleAvatar(
                          backgroundColor: _getUserTypeColor(contact.userType),
                          child: Text(
                            contact.name.substring(0, 1).toUpperCase(),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      );
                    },
                  ),
                ),

              // Buttons
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _toggleAddMemberSection,
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: selectedContacts.isEmpty
                            ? null
                            : () => _addSelectedMembers(selectedContacts),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                        ),
                        child: Text(
                          'Add ${selectedContacts.length}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Color _getUserTypeColor(String userType) {
    switch (userType.toLowerCase()) {
      case 'dean':
        return Colors.purple;
      case 'teacher':
        return Colors.orange;
      case 'staff':
        return Colors.blueAccent;
      case 'student':
      default:
        return AppColors.primaryBlue;
    }
  }

  Widget _buildMemberListItem(User member, bool isDark) {
    final isCurrentUser = member.id == _currentUserId;

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: _getUserTypeColor(member.userType),
        child: Text(
          member.name.substring(0, 1).toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Row(
        children: [
          Text(
            isCurrentUser ? 'You' : member.name,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          if (member.isAdmin) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.2),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.amber),
              ),
              child: Text(
                'Admin',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.amber[800],
                ),
              ),
            ),
          ],
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            member.userType.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          if (member.identifier.isNotEmpty)
            Text(
              member.identifier,
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.grey[500] : Colors.grey[700],
              ),
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isCurrentUser)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'You',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.blue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          // Only show remove button for admin AND if member is not the current user AND not an admin
          if (_isAdmin && !isCurrentUser && !member.isAdmin)
            IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              color: Colors.red,
              onPressed: () => _removeMember(member),
              tooltip: 'Remove Member',
            ),
        ],
      ),
    );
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
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(_isAdmin ? 'Group Admin' : 'Group Info'),
        actions: [
          // Only show edit close button for admin when editing
          if (_isAdmin && _isEditing)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _isEditing = false;
                  // Reset controllers
                  _groupNameController.text = widget.chat.name;
                  _groupDescriptionController.text =
                      widget.chat.description ?? '';
                });
              },
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                SingleChildScrollView(
                  child: Column(
                    children: [
                      // Group header (Visible to all users)
                      Container(
                        padding: const EdgeInsets.all(20),
                        color: isDark
                            ? AppColors.darkSurface
                            : AppColors.lightSurface,
                        child: Column(
                          children: [
                            // Group avatar (Only admin can edit)
                            Stack(
                              children: [
                                Container(
                                  width: 100,
                                  height: 100,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    color: widget.chat.avatarColor ??
                                        AppColors.primaryBlue,
                                    image: _selectedImage != null
                                        ? DecorationImage(
                                            image: FileImage(_selectedImage!),
                                            fit: BoxFit.cover,
                                          )
                                        : (widget.chat.avatarUrl != null
                                            ? DecorationImage(
                                                image: NetworkImage(
                                                    widget.chat.avatarUrl!),
                                                fit: BoxFit.cover,
                                              )
                                            : null),
                                  ),
                                  child: _selectedImage == null &&
                                          widget.chat.avatarUrl == null
                                      ? Center(
                                          child: Icon(
                                            Icons.group,
                                            size: 48,
                                            color: Colors.white,
                                          ),
                                        )
                                      : null,
                                ),
                                // Only show camera icon for admin when editing
                                if (_isAdmin && _isEditing)
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.blue,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: Colors.white, width: 2),
                                      ),
                                      child: IconButton(
                                        icon: const Icon(Icons.camera_alt,
                                            size: 18),
                                        color: Colors.white,
                                        onPressed: _pickImage,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            // Group name (Editable only for admin)
                            _isEditing
                                ? TextField(
                                    controller: _groupNameController,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color:
                                          isDark ? Colors.white : Colors.black,
                                    ),
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  )
                                : Text(
                                    widget.chat.name,
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color:
                                          isDark ? Colors.white : Colors.black,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                            // Group description (Editable only for admin)
                            if (_isEditing)
                              TextField(
                                controller: _groupDescriptionController,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: TextStyle(
                                  color: isDark
                                      ? Colors.grey[400]
                                      : Colors.grey[600],
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              )
                            else if (widget.chat.description != null &&
                                widget.chat.description!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  widget.chat.description!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[600],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      // ADMIN SECTION - Only visible to admin
                      if (_isAdmin && !_showAddMemberSection)
                        _buildAdminSection(isDark),

                      // Add member section - Only for admin
                      if (_isAdmin && _showAddMemberSection)
                        _buildAddMemberSection(isDark),

                      // MEMBERS SECTION - Visible to all users
                      Container(
                        margin: const EdgeInsets.only(top: 20),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Members (${_members.length})',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white : Colors.black,
                                  ),
                                ),
                                const Spacer(),
                                // Add member button - Only for admin
                                if (_isAdmin && !_showAddMemberSection)
                                  IconButton(
                                    icon: const Icon(Icons.person_add),
                                    onPressed: _toggleAddMemberSection,
                                    tooltip: 'Add Members',
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Members list
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _members.length,
                              itemBuilder: (context, index) {
                                final member = _members[index];
                                return _buildMemberListItem(member, isDark);
                              },
                            ),
                          ],
                        ),
                      ),

                      // ACTIONS SECTION - Different for admin vs regular users
                      Container(
                        margin: const EdgeInsets.symmetric(
                          vertical: 20,
                          horizontal: 16,
                        ),
                        child: Column(
                          children: [
                            // Mute notifications button (for all users)
                            ListTile(
                              leading: const Icon(Icons.notifications_off),
                              title: const Text('Mute Notifications'),
                              trailing: Switch(
                                value: false,
                                onChanged: (value) {
                                  // Toggle mute - implement this functionality
                                },
                              ),
                            ),

                            // Leave/Delete group button
                            ListTile(
                              leading: Icon(
                                _isAdmin ? Icons.delete : Icons.exit_to_app,
                                color: Colors.red,
                              ),
                              title: Text(
                                _isAdmin ? 'Delete Group' : 'Leave Group',
                                style: const TextStyle(color: Colors.red),
                              ),
                              onTap: _isAdmin ? _deleteGroup : _leaveGroup,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }



Widget _buildAdminSection(bool isDark) {
  return Column(
    children: [
      // Group Code - Only visible to admin
      if (widget.chat.groupCode != null && widget.chat.groupCode!.isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.qr_code, color: Colors.blue),
                      const SizedBox(width: 8),
                      const Text(
                        'Group Code',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.copy, size: 20),
                        onPressed: () => _copyGroupCode(context),
                        tooltip: 'Copy Group Code',
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.chat.groupCode!,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Privacy toggle for code
                  Row(
                    children: [
                      const Icon(Icons.lock_outline, size: 18, color: Colors.grey),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Allow joining by group code',
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? Colors.grey[400] : Colors.grey[700],
                          ),
                        ),
                      ),
                      Switch(
                        value: _allowJoinByCode,
                        onChanged: _isAdmin ? (value) {
                          setState(() {
                            _allowJoinByCode = value;
                          });
                          _updateGroupPrivacy();
                        } : null,
                        activeThumbColor: AppColors.primaryBlue,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

      // Group Privacy Settings - Only for admin
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.security,
                      color: _isPublic ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Privacy Settings',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Public/Private toggle
                ListTile(
                  leading: const Icon(Icons.public, color: Colors.blue),
                  title: const Text('Public Group'),
                  subtitle: Text(
                    _isPublic 
                      ? 'Anyone can find and request to join'
                      : 'Only invited members can join',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                  trailing: Switch(
                    value: _isPublic,
                    onChanged: _isAdmin ? (value) {
                      setState(() {
                        _isPublic = value;
                      });
                      _updateGroupPrivacy();
                    } : null,
                    activeThumbColor: AppColors.primaryBlue,
                  ),
                ),

                const SizedBox(height: 8),

                // Info text about privacy settings
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[900] : Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Privacy Information',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: isDark ? Colors.grey[300] : Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isPublic
                          ? '• Public groups can be found by anyone\n'
                            '• Users can request to join\n'
                            '• Admin must approve join requests'
                          : '• Private groups are hidden\n'
                            '• Only invited members can join\n'
                            '• Members can invite others',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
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

      // Edit Group Info Section - Only for admin
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.edit,
                      color: _isEditing ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isEditing ? 'Editing Group Info' : 'Group Info',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const Spacer(),
                    if (!_isEditing)
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: _startEditing,
                        tooltip: 'Edit Group Info',
                      ),
                    if (_isEditing)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.save, color: Colors.green),
                            onPressed: _saveGroupInfo,
                            tooltip: 'Save Changes',
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () {
                              setState(() {
                                _isEditing = false;
                                _groupNameController.text = widget.chat.name;
                                _groupDescriptionController.text =
                                    widget.chat.description ?? '';
                              });
                            },
                            tooltip: 'Cancel',
                          ),
                        ],
                      ),
                  ],
                ),

                const SizedBox(height: 16),

                // Group Name Field (only editable when _isEditing)
                TextField(
                  controller: _groupNameController,
                  enabled: _isEditing,
                  decoration: InputDecoration(
                    labelText: 'Group Name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixIcon: const Icon(Icons.group),
                  ),
                ),

                const SizedBox(height: 12),

                // Group Description Field (only editable when _isEditing)
                TextField(
                  controller: _groupDescriptionController,
                  enabled: _isEditing,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixIcon: const Icon(Icons.description),
                  ),
                ),

                const SizedBox(height: 12),

                // Change Group Photo Button (only when editing)
                if (_isEditing)
                  ElevatedButton.icon(
                    onPressed: _pickImage,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Change Group Photo'),
                  ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
  @override
  void dispose() {
    _groupNameController.dispose();
    _groupDescriptionController.dispose();
    super.dispose();
  }
}
