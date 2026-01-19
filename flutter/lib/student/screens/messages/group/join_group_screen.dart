// lib/student/screens/messages/group/join_group_screen.dart
import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';
import '../chat_screen.dart';
import 'package:catuc/services/messaging_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class JoinGroupScreen extends StatefulWidget {
  const JoinGroupScreen({super.key});

  @override
  State<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends State<JoinGroupScreen> {
  final TextEditingController _groupIdController = TextEditingController();
  final FocusNode _groupIdFocusNode = FocusNode();
  final MessagingService _messagingService = MessagingService();
  bool _isJoining = false;
  String _errorText = '';
  // ignore: unused_field
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _initializeMessaging();
  }

  Future<void> _initializeMessaging() async {
    final prefs = await SharedPreferences.getInstance();
    _currentUserId = prefs.getString('user_id') ?? '0';
    await _messagingService.initialize();
  }

// Alternative in join_group_screen.dart
// lib/student/screens/messages/group/join_group_screen.dart - Fixed _joinGroup method
  Future<void> _joinGroup() async {
    if (!mounted) return;

    final groupCode = _groupIdController.text.trim().toUpperCase();

    // Validate input
    if (groupCode.isEmpty) {
      setState(() {
        _errorText = 'Please enter a Group ID';
      });
      _groupIdFocusNode.requestFocus();
      return;
    }

    if (!groupCode.startsWith('GRP-')) {
      setState(() {
        _errorText = 'Group ID should start with GRP-';
      });
      _groupIdFocusNode.requestFocus();
      return;
    }

    if (groupCode.length < 8) {
      setState(() {
        _errorText = 'Group ID should be at least 8 characters';
      });
      _groupIdFocusNode.requestFocus();
      return;
    }

    setState(() {
      _isJoining = true;
      _errorText = '';
    });

    try {
      print('🔗 Attempting to join group with code: $groupCode');

      final chat = await _messagingService.joinGroupByInvite(groupCode);

      setState(() => _isJoining = false);

      if (chat != null && mounted) {
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully joined "${chat.name}"!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );

        // Navigate to the chat screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(chat: chat),
          ),
        );
      } else {
        setState(() {
          _errorText = 'Failed to join group. Please try again.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isJoining = false);

        String errorMessage = e.toString();
        if (errorMessage.contains('SocketException') ||
            errorMessage.contains('Failed host lookup')) {
          _errorText = 'Network error. Please check your internet connection.';
        } else if (errorMessage.contains('Group not found')) {
          _errorText = 'Group not found. Please check the Group ID.';
        } else if (errorMessage.contains('Please login first') ||
            errorMessage.contains('unauthorized')) {
          _errorText = 'Please login again.';
          // Optionally redirect to login
          // Navigator.pushReplacementNamed(context, '/login');
        } else if (errorMessage.contains('already a member')) {
          _errorText = 'You are already a member of this group.';
        } else if (errorMessage.contains('not public')) {
          _errorText = 'This group is private. You need an invitation.';
        } else {
          // Extract just the error message without the full exception
          final lines = errorMessage.split('\n');
          if (lines.isNotEmpty) {
            _errorText = 'Error: ${lines.first.replaceAll('Exception: ', '')}';
          } else {
            _errorText = 'An error occurred. Please try again.';
          }
        }
      }
      print('❌ Error joining group: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;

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
          'Join Group',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: screenWidth * 0.6,
                height: screenWidth * 0.6,
                margin: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.group_add_rounded,
                  size: screenWidth * 0.3,
                  color: AppColors.primaryBlue,
                ),
              ),
            ),
            Text(
              'Join a Group',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter the Group ID shared by the group admin',
              style: TextStyle(
                fontSize: 16,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'Group ID',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _groupIdController,
              focusNode: _groupIdFocusNode,
              decoration: InputDecoration(
                hintText: 'e.g., GRP-4829',
                hintStyle: TextStyle(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
                prefixIcon: const Icon(Icons.numbers),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDark
                        ? AppColors.darkSurface.withOpacity(0.5)
                        : Colors.grey.shade400,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: AppColors.primaryBlue,
                    width: 2,
                  ),
                ),
                errorText: _errorText.isNotEmpty ? _errorText : null,
                errorStyle: const TextStyle(color: Colors.red, fontSize: 14),
              ),
              style: TextStyle(
                fontSize: 16,
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.lightTextPrimary,
              ),
              textCapitalization: TextCapitalization.characters,
              onSubmitted: (_) => _joinGroup(),
            ),
            const SizedBox(height: 8),
            Text(
              'Group IDs are in the format GRP-XXXX',
              style: TextStyle(
                fontSize: 13,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isJoining ? null : _joinGroup,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                  shadowColor: Colors.transparent,
                ),
                child: _isJoining
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Join Group',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: Divider(
                    color: isDark
                        ? AppColors.darkTextSecondary.withOpacity(0.3)
                        : Colors.grey.shade400,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'OR',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: Divider(
                    color: isDark
                        ? AppColors.darkTextSecondary.withOpacity(0.3)
                        : Colors.grey.shade400,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Text(
              'How to find a Group ID:',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '1. Ask the group admin to share the Group ID with you\n'
              '2. Group IDs are usually shared in the format GRP-XXXX\n'
              '3. Make sure you have the correct Group ID before joining\n'
              '4. You can only join groups that are set to allow new members',
              style: TextStyle(
                fontSize: 14,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurface.withOpacity(0.5)
                    : AppColors.primaryBlue.withOpacity(0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? AppColors.darkSurface.withOpacity(0.3)
                      : AppColors.primaryBlue.withOpacity(0.1),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.help_outline,
                        color: AppColors.primaryBlue,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Need help?',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'If you\'re having trouble joining a group:\n'
                    '• Contact the group admin for the correct Group ID\n'
                    '• Make sure the group allows new members\n'
                    '• Check your internet connection\n'
                    '• Try again later if the server is busy',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _groupIdController.dispose();
    _groupIdFocusNode.dispose();
    super.dispose();
  }
}
