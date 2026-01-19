// lib/student/screens/messages/profile_screen.dart - UPDATED
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/services/messaging_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../chat_screen.dart';
import '../data/user_data.dart';

class ProfileScreen extends StatefulWidget {
  final String userId;
  
  const ProfileScreen({
    super.key,
    required this.userId,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final MessagingService _messagingService = MessagingService();
  User? _user;
  bool _isLoading = true;
  // ignore: unused_field
  String? _currentUserId;
  
  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }
  
  Future<void> _loadUserProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _currentUserId = prefs.getString('user_id');
      
      await _messagingService.initialize();
      
      // Search for the user
      final users = await _messagingService.searchUsers(widget.userId);
      
      if (users.isNotEmpty) {
        final user = users.firstWhere(
          (u) => u.id == widget.userId,
          orElse: () => users.first,
        );
        
        setState(() {
          _user = user;
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print('Error loading profile: $e');
      setState(() => _isLoading = false);
    }
  }
  
  Future<void> _startChat() async {
    if (_user == null) return;
    
    try {
      final chat = await _messagingService.startPrivateChat(_user!.id);
      
      if (chat != null && mounted) {
        Navigator.pop(context); // Close profile
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(chat: chat),
          ),
        );
      }
    } catch (e) {
      print('Error starting chat: $e');
    }
  }
  
  // Helper method to get identifier label based on user type
  String _getIdentifierLabel(String userType) {
    switch (userType.toLowerCase()) {
      case 'dean':
        return 'Dean ID';
      case 'teacher':
      case 'staff':
        return 'Staff ID';
      case 'student':
      default:
        return 'Matric Number';
    }
  }
  
  // Helper method to get identifier value
  String _getIdentifier(User user) {
    if (user.identifier.isNotEmpty) return user.identifier;
    
    if (user.userType == 'student' && user.matricNumber != null && user.matricNumber!.isNotEmpty) {
      return user.matricNumber!;
    } else if (user.userType == 'dean' && user.deanId != null && user.deanId!.isNotEmpty) {
      return user.deanId!;
    } else if ((user.userType == 'teacher' || user.userType == 'staff') && 
               user.staffId != null && user.staffId!.isNotEmpty) {
      return user.staffId!;
    }
    
    return 'No ID';
  }
  
  // Helper method to get color based on user type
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
  
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Profile'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _user == null
              ? Center(
                  child: Text(
                    'User not found',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Profile photo with user type indicator
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 60,
                            backgroundColor: _getUserTypeColor(_user!.userType),
                            child: Text(
                              _user!.name.substring(0, 1).toUpperCase(),
                              style: const TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: _getUserTypeColor(_user!.userType),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: Center(
                                child: Text(
                                  _getUserTypeInitial(_user!.userType),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 20),
                      
                      // Name
                      Text(
                        _user!.name,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      
                      const SizedBox(height: 10),
                      
                      // User type badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _getUserTypeColor(_user!.userType).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _getUserTypeColor(_user!.userType),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          _user!.userType.toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _getUserTypeColor(_user!.userType),
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 20),
                      
                      // Identifier
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.grey[800] : Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _getIdentifierLabel(_user!.userType),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.grey[300] : Colors.grey[700],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _getIdentifier(_user!),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 20),
                      
                      // Status/online indicator
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: _user!.isOnline
                                  ? Colors.green
                                  : Colors.grey,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _user!.isOnline ? 'Online' : 'Offline',
                            style: TextStyle(
                              color: _user!.isOnline
                                  ? Colors.green
                                  : (isDark ? Colors.grey[400] : Colors.grey[600]),
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 30),
                      
                      // Action buttons
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _startChat,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Send Message',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 10),
                      
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () {
                            // Block user functionality
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            side: const BorderSide(color: Colors.red),
                          ),
                          child: const Text(
                            'Block User',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ),
                      
                      // Additional info if available
                      if (_user!.email != null && _user!.email!.isNotEmpty)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 20),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.grey[800] : Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Contact Info',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.grey[300] : Colors.grey[700],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _user!.email!,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
  
  String _getUserTypeInitial(String userType) {
    switch (userType.toLowerCase()) {
      case 'dean':
        return 'D';
      case 'teacher':
        return 'T';
      case 'staff':
        return 'S';
      case 'student':
      default:
        return 'ST';
    }
  }
}