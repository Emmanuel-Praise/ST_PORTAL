// lib/student/screens/messages/group/create_group_screen.dart - UPDATED

import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';
import 'package:catuc/services/messaging_service.dart';
import 'package:catuc/student/screens/messages/data/user_data.dart';
import 'package:catuc/student/screens/messages/data/chat_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final MessagingService _messagingService = MessagingService();
  final List<String> _selectedMembers = [];
  List<User> _contactsFromChats = []; // Users from private conversations
  List<User> _filteredContacts = []; // Filtered contacts for search
  bool _isCreating = false;
  bool _isLoading = false;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() {
      setState(() {});
    });
    _initialize();
  }

  Future<void> _initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _currentUserId = prefs.getString('user_id') ?? '0';
    await _messagingService.initialize();
    await _loadContactsFromChats();
  }

Future<void> _loadContactsFromChats() async {
  setState(() => _isLoading = true);
  try {
    print('📥 Loading contacts from chats...');
    
    // Get all conversations
    final conversations = await _messagingService.getUserConversations();
    
    // Filter only private chats
    final privateChats = conversations.where((chat) => chat.type == ChatType.private).toList();
    
    // Instead of searching for users, extract names from chat data
    final List<User> contacts = [];
    
    for (final chat in privateChats) {
      // The chat name should be the other user's name
      final otherUserName = chat.name;
      
      // Get the participant ID that's not the current user
      String? otherUserId;
      for (final participantId in chat.participants) {
        if (participantId != _currentUserId) {
          otherUserId = participantId;
          break;
        }
      }
      
      if (otherUserId != null && otherUserName.isNotEmpty) {
        final user = User(
          id: otherUserId,
          name: otherUserName,
          identifier: '', // You can extract from chat subtitle if available
          userType: 'student', // Default type
        );
        
        // Avoid duplicates
        if (!contacts.any((u) => u.id == user.id)) {
          contacts.add(user);
          print('✅ Added contact from chat: ${user.name} (ID: ${user.id})');
        }
      }
    }
    
    setState(() {
      _contactsFromChats = contacts;
      _filteredContacts = contacts;
      _isLoading = false;
    });
    
    print('🎉 Loaded ${contacts.length} contacts');
    
  } catch (e) {
    setState(() => _isLoading = false);
    print('❌ Error loading contacts: $e');
  }
}


  void _filterContacts(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredContacts = _contactsFromChats;
      });
      return;
    }
    
    final lowerQuery = query.toLowerCase();
    setState(() {
      _filteredContacts = _contactsFromChats.where((user) {
        return user.name.toLowerCase().contains(lowerQuery) ||
               user.identifier.toLowerCase().contains(lowerQuery) ||
               (user.email?.toLowerCase().contains(lowerQuery) ?? false) ||
               (user.username?.toLowerCase().contains(lowerQuery) ?? false);
      }).toList();
    });
  }

  void _toggleMember(String userId) {
    setState(() {
      if (_selectedMembers.contains(userId)) {
        _selectedMembers.remove(userId);
      } else {
        _selectedMembers.add(userId);
      }
    });
  }

  void _removeMember(String userId) {
    setState(() {
      _selectedMembers.remove(userId);
    });
  }

  Widget _buildSelectedMembersSection(bool isDark) {
    if (_selectedMembers.isEmpty) return const SizedBox.shrink();
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Selected (${_selectedMembers.length})',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.lightTextPrimary,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => setState(() => _selectedMembers.clear()),
                child: Text(
                  'Clear all',
                  style: TextStyle(
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 90,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _selectedMembers.length,
              itemBuilder: (context, index) {
                final userId = _selectedMembers[index];
                final user = _contactsFromChats.firstWhere(
                  (u) => u.id == userId,
                  orElse: () => User(
                    id: '',
                    name: 'Unknown',
                    identifier: '',
                    userType: 'student',
                  ),
                );

                return Container(
                  margin: const EdgeInsets.only(right: 12),
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: _getUserTypeColor(user.userType),
                            child: Text(
                              user.name.isNotEmpty
                                  ? user.name.substring(0, 1).toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: GestureDetector(
                              onTap: () => _removeMember(userId),
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 60,
                        child: Text(
                          user.name.split(' ').first,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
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

  Widget _buildContactListItem(User user, bool isDark) {
    final isSelected = _selectedMembers.contains(user.id);
    
    return ListTile(
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: _getUserTypeColor(user.userType),
        child: Text(
          user.name.isNotEmpty
              ? user.name.substring(0, 1).toUpperCase()
              : '?',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      title: Text(
        user.name,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: isDark
              ? AppColors.darkTextPrimary
              : AppColors.lightTextPrimary,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (user.identifier.isNotEmpty)
            Text(
              user.identifier,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: _getUserTypeColor(user.userType).withOpacity(0.2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              user.userType.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: _getUserTypeColor(user.userType),
              ),
            ),
          ),
        ],
      ),
      trailing: Checkbox(
        value: isSelected,
        onChanged: (_) => _toggleMember(user.id),
        activeColor: AppColors.primaryBlue,
      ),
      onTap: () => _toggleMember(user.id),
    );
  }

  Future<void> _createGroup() async {
    final groupName = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    
    if (groupName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a group name'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    if (_selectedMembers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one member'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    if (_isCreating) return;

    setState(() => _isCreating = true);

    try {
      print('📤 Creating group: $groupName with ${_selectedMembers.length} members');
      
      final chat = await _messagingService.createGroup(
        name: groupName,
        memberIds: _selectedMembers,
        description: description.isNotEmpty ? description : 'Group created by You',
      );

      setState(() => _isCreating = false);

      if (chat != null && mounted) {
        print('✅ Group created successfully: ${chat.name}');
        // Return the created chat to the previous screen
        Navigator.pop(context, chat);
      } else {
        print('❌ Failed to create group');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to create group'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      setState(() => _isCreating = false);
      print('❌ Error creating group: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool canCreate =
        _nameController.text.trim().isNotEmpty && _selectedMembers.isNotEmpty;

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
        title: const Text(
          'Create New Group',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (canCreate)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: TextButton(
                onPressed: _createGroup,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: AppColors.primaryBlue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: _isCreating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Create',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Group name input
                Container(
                  padding: const EdgeInsets.all(16),
                  color:
                      isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  child: TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: 'Group Name (Required)',
                      hintStyle: TextStyle(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(0),
                    ),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightTextPrimary,
                    ),
                  ),
                ),
                
                // Group description (optional)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  child: TextField(
                    controller: _descriptionController,
                    decoration: InputDecoration(
                      hintText: 'Group Description (Optional)',
                      hintStyle: TextStyle(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(0),
                    ),
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightTextPrimary,
                    ),
                    maxLines: 2,
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Selected members section
                _buildSelectedMembersSection(isDark),
                
                if (_selectedMembers.isNotEmpty) const Divider(height: 1),
                
                // Search bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search your contacts...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: isDark ? Colors.grey[800] : Colors.grey[100],
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                _filterContacts('');
                              },
                            )
                          : null,
                    ),
                    onChanged: _filterContacts,
                  ),
                ),
                
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Text(
                        'Contacts from Chats (${_filteredContacts.length})',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_selectedMembers.length} selected',
                        style: TextStyle(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Contacts list
                Expanded(
                  child: _filteredContacts.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.people_outline,
                                size: 64,
                                color: isDark ? Colors.grey[600] : Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _contactsFromChats.isEmpty
                                    ? 'No contacts found\nStart private chats first'
                                    : 'No matching contacts found',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 16),
                          itemCount: _filteredContacts.length,
                          itemBuilder: (context, index) {
                            final user = _filteredContacts[index];
                            return _buildContactListItem(user, isDark);
                          },
                        ),
                ),
              ],
            ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _searchController.dispose();
    super.dispose();
  }
}