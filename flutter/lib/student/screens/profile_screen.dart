// lib/student/screens/profile_screen.dart - COMPLETE CORRECTED VERSION
import 'package:catuc/student/services/profile_service.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;


class ProfileScreen extends StatefulWidget {
  final String matricule;
  final VoidCallback onLogout;

  const ProfileScreen({
    super.key,
    required this.matricule,
    required this.onLogout,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Student data
  Map<String, dynamic>? _studentData;
  bool _isLoading = true;
  String _errorMessage = '';
  bool _isEditing = false;
  File? _profileImage;

  // Controllers for editing
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _nicknameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  // Password change fields
  final TextEditingController _currentPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  bool _showPasswordChange = false;
  bool _isChangingPassword = false;

  // Privacy settings
  bool _showNicknameToClassmates = true;
  bool _showEmailToClassmates = false;
  bool _showPhoneToClassmates = false;

  // Track image loading
  bool _isImageLoading = false;

  @override
  void initState() {
    super.initState();
    print('🔄 Loading profile for matricule: ${widget.matricule}');
    _loadStudentProfile();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _nicknameController.dispose();
    _bioController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

Future<void> _loadStudentProfile() async {
  setState(() {
    _isLoading = true;
    _errorMessage = '';
  });

  try {
    print('🔍 Loading profile for matricule: ${widget.matricule}');
    
    final data = await StudentProfileService.getStudentProfile(widget.matricule);
    
    print('📥 Profile loaded successfully: ${data.containsKey('full_name')}');
    print('📸 Photo URL: ${data['profile_photo_url']}');
    print('📝 Full profile data: $data');
    
    if (data.isEmpty) {
      throw Exception('Profile data is empty');
    }
    
    setState(() {
      _studentData = data;
      
      // Set controllers with data
      _emailController.text = data['email'] ?? '';
      _phoneController.text = data['phone']?.toString() ?? '';
      _addressController.text = data['address'] ?? '';
      
      // Set nickname to full name by default if empty
      final nickname = data['nickname'] ?? '';
      if (nickname.isEmpty && data['full_name'] != null) {
        _nicknameController.text = data['full_name']!;
      } else {
        _nicknameController.text = nickname;
      }
      
      _bioController.text = data['bio'] ?? '';
      _showNicknameToClassmates = data['show_nickname_to_classmates'] ?? true;
      _showEmailToClassmates = data['show_email_to_classmates'] ?? false;
      _showPhoneToClassmates = data['show_phone_to_classmates'] ?? false;
    });
    
  } catch (e) {
    print('❌ Error loading profile: $e');
    print('❌ Error type: ${e.runtimeType}');
    print('❌ Stack trace: ${e.toString()}');
    
    setState(() {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      
      // If it's an auth error, suggest logging out
      if (e.toString().contains('login') || 
          e.toString().contains('token') || 
          e.toString().contains('authentication')) {
        _errorMessage = 'Session expired. Please log in again.';
      }
    });
  } finally {
    setState(() {
      _isLoading = false;
    });
  }
}

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);

      if (pickedFile != null) {
        // Set temporary image for immediate display
        setState(() {
          _profileImage = File(pickedFile.path);
        });
        
        // Upload to server
        await _uploadProfileImage(File(pickedFile.path));
      }
    } catch (e) {
      print('❌ Error picking image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking image: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _uploadProfileImage(File image) async {
    setState(() {
      _isImageLoading = true;
    });

    try {
      print('📤 Starting photo upload...');
      
      final result = await StudentProfileService.uploadProfilePhoto(
        widget.matricule,
        image,
      );
      
      print('✅ Photo upload result: $result');
      
      // Update local data with new photo URL
      if (result['profile_photo_url'] != null) {
        // Reload the entire profile to get fresh data
        await _loadStudentProfile();
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile photo updated successfully'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('❌ Error uploading photo: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to upload photo: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      setState(() {
        _isImageLoading = false;
      });
    }
  }

  Future<void> _updateProfile() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Prepare data for update
      final updatedData = {
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim().replaceAll(RegExp(r'[^0-9]'), ''),
        'address': _addressController.text.trim(),
        'nickname': _nicknameController.text.trim(),
        'bio': _bioController.text.trim(),
        'show_nickname_to_classmates': _showNicknameToClassmates,
        'show_email_to_classmates': _showEmailToClassmates,
        'show_phone_to_classmates': _showPhoneToClassmates,
      };

      print('📤 Sending update data: $updatedData');
      
      // Send update
      final updatedProfile = await StudentProfileService.updateStudentProfile(
        widget.matricule,
        updatedData,
      );

      // Update local data immediately
      setState(() {
        _studentData = updatedProfile;
        _isEditing = false;
      });

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
          duration: Duration(seconds: 2),
        ),
      );

    } catch (e) {
      print('❌ Error updating profile: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update profile: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _changePassword() async {
    // Validate passwords
    if (_newPasswordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('New passwords do not match'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_newPasswordController.text.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password must be at least 8 characters'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() {
      _isChangingPassword = true;
    });

    try {
      await StudentProfileService.changePassword(
        widget.matricule,
        _currentPasswordController.text,
        _newPasswordController.text,
        _confirmPasswordController.text,
      );

      // Clear password fields
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();

      // Hide password change form
      setState(() {
        _showPasswordChange = false;
      });

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password changed successfully'),
          duration: Duration(seconds: 2),
        ),
      );

    } catch (e) {
      print('❌ Error changing password: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to change password: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      setState(() {
        _isChangingPassword = false;
      });
    }
  }

  void _startEditing() {
    setState(() {
      _isEditing = true;
    });
  }

  void _cancelEditing() {
    // Reset controllers to current data
    if (_studentData != null) {
      _emailController.text = _studentData!['email'] ?? '';
      _phoneController.text = _studentData!['phone']?.toString() ?? '';
      _addressController.text = _studentData!['address'] ?? '';
      _nicknameController.text = _studentData!['nickname'] ?? _studentData!['full_name'] ?? '';
      _bioController.text = _studentData!['bio'] ?? '';
      _showNicknameToClassmates = _studentData!['show_nickname_to_classmates'] ?? true;
      _showEmailToClassmates = _studentData!['show_email_to_classmates'] ?? false;
      _showPhoneToClassmates = _studentData!['show_phone_to_classmates'] ?? false;
    }
    
    setState(() {
      _isEditing = false;
    });
  }

  void _togglePasswordChange() {
    setState(() {
      _showPasswordChange = !_showPasswordChange;
      if (!_showPasswordChange) {
        _currentPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
      }
    });
  }

  Widget _buildLoading() {
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkSurface
            : AppColors.lightSurface,
        elevation: 0,
        title: const Text(
          'Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading profile...'),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        elevation: 0,
        title: const Text(
          'Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red,
              ),
              const SizedBox(height: 16),
              Text(
                'Error Loading Profile',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 200,
                height: 50,
                child: ElevatedButton(
                  onPressed: _loadStudentProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Try Again'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditableField({
    required String label,
    required String value,
    required TextEditingController controller,
    required bool isEditing,
    bool isReadOnly = false,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        isEditing && !isReadOnly
            ? TextField(
                controller: controller,
                enabled: !isReadOnly,
                style: TextStyle(
                  fontSize: 16,
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.lightTextPrimary,
                ),
                keyboardType: keyboardType,
                maxLines: maxLines,
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: isDark
                          ? AppColors.darkSurface.withOpacity(0.5)
                          : Colors.grey.shade400,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: AppColors.primaryBlue,
                      width: 2,
                    ),
                  ),
                ),
              )
            : Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurface.withOpacity(0.3)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
              ),
      ],
    );
  }

  Widget _buildPrivacySwitch({
    required String title,
    required String description,
    required bool value,
    required Function(bool) onChanged,
    bool isEditing = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isDark
                ? Colors.grey.shade800
                : Colors.grey.shade300,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: isEditing ? onChanged : null,
            activeColor: AppColors.primaryBlue,
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordChangeForm() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.2)
                : Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Change Password',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.lightTextPrimary,
                ),
              ),
              IconButton(
                onPressed: _togglePasswordChange,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildEditableField(
            label: 'Current Password',
            value: '',
            controller: _currentPasswordController,
            isEditing: true,
            keyboardType: TextInputType.visiblePassword,
          ),
          const SizedBox(height: 16),
          _buildEditableField(
            label: 'New Password',
            value: '',
            controller: _newPasswordController,
            isEditing: true,
            keyboardType: TextInputType.visiblePassword,
          ),
          const SizedBox(height: 16),
          _buildEditableField(
            label: 'Confirm New Password',
            value: '',
            controller: _confirmPasswordController,
            isEditing: true,
            keyboardType: TextInputType.visiblePassword,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isChangingPassword ? null : _changePassword,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isChangingPassword
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Change Password',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: isDark
              ? AppColors.darkTextSecondary
              : AppColors.lightTextSecondary,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value.isNotEmpty ? value : 'Not set',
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
        ),
      ],
    );
  }

  // Helper method to build profile image widget
  Widget _buildProfileImage(double screenWidth) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Show loading indicator if image is being uploaded
    if (_isImageLoading) {
      return Container(
        width: screenWidth * 0.35,
        height: screenWidth * 0.35,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primaryBlue, width: 3),
        ),
        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.primaryBlue,
          ),
        ),
      );
    }
    
    // Show newly picked image immediately
    if (_profileImage != null) {
      return Container(
        width: screenWidth * 0.35,
        height: screenWidth * 0.35,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primaryBlue, width: 3),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(screenWidth * 0.35),
          child: Image.file(
            _profileImage!,
            fit: BoxFit.cover,
          ),
        ),
      );
    }
    
    // Show image from API if available
    final photoUrl = _studentData?['profile_photo_url'];
    if (photoUrl != null && photoUrl.toString().isNotEmpty && photoUrl.toString() != 'null') {
      print('🖼️ Loading profile photo from: $photoUrl');
      
      return Container(
        width: screenWidth * 0.35,
        height: screenWidth * 0.35,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primaryBlue, width: 3),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(screenWidth * 0.35),
          child: Image.network(
            photoUrl.toString(),
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Center(
                child: CircularProgressIndicator(
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded /
                          loadingProgress.expectedTotalBytes!
                      : null,
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              print('❌ Error loading profile image: $error');
              return _buildPlaceholder(screenWidth);
            },
          ),
        ),
      );
    }
    
    // Show placeholder if no image
    return _buildPlaceholder(screenWidth);
  }

  Widget _buildPlaceholder(double screenWidth) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      width: screenWidth * 0.35,
      height: screenWidth * 0.35,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primaryBlue, width: 3),
        color: AppColors.primaryBlue.withOpacity(0.1),
      ),
      child: Center(
        child: Text(
          (_studentData?['first_name']?[0] ?? 'S').toUpperCase(),
          style: TextStyle(
            fontSize: screenWidth * 0.12,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryBlue,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _studentData == null) return _buildLoading();
    if (_errorMessage.isNotEmpty && _studentData == null) return _buildError();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: isDark
            ? AppColors.darkSurface
            : AppColors.lightSurface,
        elevation: 0,
        title: const Text(
          'Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (!_isEditing && !_showPasswordChange)
            IconButton(
              onPressed: _startEditing,
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit Profile',
            ),
          if (_isEditing)
            IconButton(
              onPressed: _updateProfile,
              icon: const Icon(Icons.check, color: Colors.green),
              tooltip: 'Save Changes',
            ),
          if (_isEditing)
            IconButton(
              onPressed: _cancelEditing,
              icon: const Icon(Icons.close, color: Colors.red),
              tooltip: 'Cancel Editing',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (_showPasswordChange) _buildPasswordChangeForm(),

            // Profile Header with Image
            Stack(
              children: [
                // Profile Image
                _buildProfileImage(screenWidth),

                // Camera Icon for editing
                if (_isEditing)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark ? AppColors.darkSurface : Colors.white,
                          width: 3,
                        ),
                      ),
                      child: IconButton(
                        onPressed: _pickImage,
                        icon: const Icon(
                          Icons.camera_alt,
                          size: 18,
                          color: Colors.white,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 20),

            // Display Name
            Text(
              _studentData?['display_name'] ?? _studentData?['full_name'] ?? 'Student',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.lightTextPrimary,
              ),
            ),

            const SizedBox(height: 4),

            // Real Name (if nickname is being used)
            if (_studentData?['nickname'] != null &&
                _studentData?['nickname']!.isNotEmpty &&
                _studentData?['nickname'] != _studentData?['full_name'])
              Text(
                '(${_studentData?['full_name']})',
                style: TextStyle(
                  fontSize: 14,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),

            const SizedBox(height: 4),

            // Matric Number
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _studentData?['matricule'] ?? widget.matricule,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryBlue,
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Bio
            if (_studentData?['bio'] != null && _studentData!['bio'].isNotEmpty)
              Text(
                _studentData!['bio'],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),

            const SizedBox(height: 32),

            // Personal Info Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? Colors.black.withOpacity(0.2)
                        : Colors.grey.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline_rounded,
                        color: AppColors.primaryBlue,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Personal Information',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Real Name (non-editable)
                  _buildEditableField(
                    label: 'Full Name',
                    value: _studentData?['full_name'] ?? 'Loading...',
                    controller: TextEditingController(
                        text: _studentData?['full_name'] ?? ''),
                    isEditing: false,
                    isReadOnly: true,
                  ),

                  const SizedBox(height: 16),

                  // Nickname (editable) - default to full name
                  _buildEditableField(
                    label: 'Nickname (What classmates call you)',
                    value: _nicknameController.text.isNotEmpty 
                        ? _nicknameController.text 
                        : (_studentData?['full_name'] ?? ''),
                    controller: _nicknameController,
                    isEditing: _isEditing,
                  ),

                  const SizedBox(height: 16),

                  // Email (editable)
                  _buildEditableField(
                    label: 'Email Address',
                    value: _studentData?['email'] ?? '',
                    controller: _emailController,
                    isEditing: _isEditing,
                    keyboardType: TextInputType.emailAddress,
                  ),

                  const SizedBox(height: 16),

                  // Phone (editable)
                  _buildEditableField(
                    label: 'Phone Number',
                    value: _studentData?['phone']?.toString() ?? '',
                    controller: _phoneController,
                    isEditing: _isEditing,
                    keyboardType: TextInputType.phone,
                  ),

                  const SizedBox(height: 16),

                  // Address (editable)
                  _buildEditableField(
                    label: 'Address',
                    value: _studentData?['address'] ?? '',
                    controller: _addressController,
                    isEditing: _isEditing,
                    maxLines: 2,
                  ),

                  const SizedBox(height: 16),

                  // Bio (editable)
                  _buildEditableField(
                    label: 'Bio (About me)',
                    value: _studentData?['bio'] ?? '',
                    controller: _bioController,
                    isEditing: _isEditing,
                    maxLines: 3,
                  ),
                ],
              ),
            ),

            // Privacy Settings Card
            if (_isEditing)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? Colors.black.withOpacity(0.2)
                          : Colors.grey.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Row(
                      children: [
                        Icon(
                          Icons.privacy_tip_outlined,
                          color: AppColors.primaryBlue,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Privacy Settings',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Privacy switches
                    _buildPrivacySwitch(
                      title: 'Show Nickname to Classmates',
                      description: 'Display your nickname instead of real name to classmates',
                      value: _showNicknameToClassmates,
                      onChanged: (value) {
                        setState(() {
                          _showNicknameToClassmates = value;
                        });
                      },
                      isEditing: _isEditing,
                    ),

                    _buildPrivacySwitch(
                      title: 'Show Email to Classmates',
                      description: 'Allow classmates to see your email address',
                      value: _showEmailToClassmates,
                      onChanged: (value) {
                        setState(() {
                          _showEmailToClassmates = value;
                        });
                      },
                      isEditing: _isEditing,
                    ),

                    _buildPrivacySwitch(
                      title: 'Show Phone to Classmates',
                      description: 'Allow classmates to see your phone number',
                      value: _showPhoneToClassmates,
                      onChanged: (value) {
                        setState(() {
                          _showPhoneToClassmates = value;
                        });
                      },
                      isEditing: _isEditing,
                    ),
                  ],
                ),
              ),

            // Academic Info Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? Colors.black.withOpacity(0.2)
                        : Colors.grey.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Row(
                    children: [
                      Icon(
                        Icons.school_outlined,
                        color: AppColors.primaryBlue,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Academic Information',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Faculty (non-editable) - from registrar database
                  _buildInfoRow(
                    icon: Icons.business_outlined,
                    label: 'Faculty',
                    value: _studentData?['faculty'] ?? 'Not available',
                  ),

                  const SizedBox(height: 16),

                  // Department (non-editable) - from registrar database
                  _buildInfoRow(
                    icon: Icons.account_balance_outlined,
                    label: 'Department',
                    value: _studentData?['department'] ?? 'Not available',
                  ),

                  const SizedBox(height: 16),

                  // Level (non-editable) - from registrar database
                  _buildInfoRow(
                    icon: Icons.timeline_outlined,
                    label: 'Level',
                    value: _studentData?['level'] ?? 'Not available',
                  ),

                  const SizedBox(height: 16),

                  // Matric Number (non-editable)
                  _buildInfoRow(
                    icon: Icons.badge_outlined,
                    label: 'Matriculation Number',
                    value: _studentData?['matricule'] ?? widget.matricule,
                  ),
                ],
              ),
            ),

            // Security Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? Colors.black.withOpacity(0.2)
                        : Colors.grey.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Row(
                    children: [
                      Icon(
                        Icons.security_outlined,
                        color: AppColors.primaryBlue,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Security',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Change Password Button
                  ListTile(
                    onTap: _togglePasswordChange,
                    leading: Icon(
                      Icons.lock_outline,
                      color: AppColors.primaryBlue,
                    ),
                    title: Text(
                      'Change Password',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.lightTextPrimary,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    contentPadding: EdgeInsets.zero,
                  ),

                  const SizedBox(height: 16),

                  // Logout Button
                  ListTile(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Logout'),
                          content: const Text('Are you sure you want to logout?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                                widget.onLogout();
                              },
                              child: const Text(
                                'Logout',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    leading: const Icon(
                      Icons.logout_outlined,
                      color: Colors.red,
                    ),
                    title: const Text(
                      'Logout',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.red,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),

            // Action Buttons with Fixed Sizes
            if (_isEditing) ...[
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton(
                        onPressed: _cancelEditing,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _updateProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Save Changes',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (!_showPasswordChange) ...[
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _startEditing,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      label: const Text(
                        'Edit Profile',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _togglePasswordChange,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryBlue,
                        side: BorderSide(color: AppColors.primaryBlue),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.lock_outline, size: 20),
                      label: const Text(
                        'Change Password',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}