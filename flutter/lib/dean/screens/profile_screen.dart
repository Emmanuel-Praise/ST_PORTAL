// lib/dean/screens/profile_screen.dart - COMPLETE FIXED VERSION WITH DATABASE SYNC
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/dean/services/dean_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final DeanApiService _apiService = DeanApiService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // Profile data
  Map<String, dynamic> _deanData = {};
  bool _isLoading = true;
  bool _isSaving = false;
  String _error = '';
  String? _currentDeanId;

  // Editable fields
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  // Edit mode
  bool _isEditing = false;
  bool _isChangingPassword = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      setState(() {
        _isLoading = true;
        _error = '';
      });

      print('🔄 Loading profile data...');

      // First validate the user is a dean
      final validation = await _apiService.validateDeanUser();
      if (!validation['is_valid']) {
        throw Exception(validation['error'] ??
            'User validation failed. Please login as a dean.');
      }

      _currentDeanId = validation['dean_id'];
      print('🔍 Loading profile for dean ID: $_currentDeanId');

      final data = await _apiService.getCurrentDeanProfile();

      print('✅ Profile data received successfully');

      // Update controllers with current data
      _firstNameController.text = data['first_name']?.toString() ?? '';
      _lastNameController.text = data['last_name']?.toString() ?? '';
      _emailController.text = data['email']?.toString() ?? '';
      _phoneController.text = data['phone']?.toString() ?? '';

      setState(() {
        _deanData = data;
        _isLoading = false;
        _isEditing = false;
        _isChangingPassword = false;
      });
    } catch (e) {
      print('❌ Error loading profile: $e');
      setState(() {
        _error =
            'Failed to load profile: ${e.toString().replaceAll('Exception: ', '')}';
        _isLoading = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      setState(() {
        _isSaving = true;
        _error = '';
      });

      print('💾 Saving profile changes to database...');

      // Get updated data
      final updatedFirstName = _firstNameController.text.trim();
      final updatedLastName = _lastNameController.text.trim();
      final updatedEmail = _emailController.text.trim();
      final updatedPhone = _phoneController.text.trim();
      final currentPassword = _currentPasswordController.text.trim();
      final newPassword = _newPasswordController.text.trim();
      final confirmPassword = _confirmPasswordController.text.trim();

      // Validate email format
      if (!updatedEmail.contains('@') || !updatedEmail.contains('.')) {
        throw Exception('Please enter a valid email address');
      }

      // Update profile in database
      final updatedProfile = await _apiService.updateCurrentDeanProfile(
        firstName: updatedFirstName,
        lastName: updatedLastName,
        email: updatedEmail,
        phone: updatedPhone.isNotEmpty ? updatedPhone : null,
      );

      // Update local data with response from server
      setState(() {
        _deanData = updatedProfile;
      });

      // Update SharedPreferences with new data
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('first_name', updatedFirstName);
      await prefs.setString('last_name', updatedLastName);
      await prefs.setString('email', updatedEmail);

      print('✅ Profile updated in database successfully');

      // If password change is requested
      if (_isChangingPassword && newPassword.isNotEmpty) {
        // Validate passwords
        if (currentPassword.isEmpty) {
          throw Exception('Current password is required to change password');
        }

        if (newPassword.length < 6) {
          throw Exception('New password must be at least 6 characters');
        }

        if (newPassword != confirmPassword) {
          throw Exception('New passwords do not match');
        }

        // Change password in database
        await _apiService.changeCurrentDeanPassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        );

        print('✅ Password changed in database successfully');
      }

      // Exit edit mode
      setState(() {
        _isEditing = false;
        _isChangingPassword = false;
        _isSaving = false;
      });

      // Clear password fields
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('❌ Error saving profile: $e');
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _cancelEdit() {
    // Reset controllers to original values
    _firstNameController.text = _deanData['first_name']?.toString() ?? '';
    _lastNameController.text = _deanData['last_name']?.toString() ?? '';
    _emailController.text = _deanData['email']?.toString() ?? '';
    _phoneController.text = _deanData['phone']?.toString() ?? '';

    // Clear password fields
    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();

    setState(() {
      _isEditing = false;
      _isChangingPassword = false;
      _error = '';
    });
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(
              'Loading profile...',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 20),
              const Text(
                'Failed to Load Profile',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  _error,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: _loadProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 30, vertical: 12),
                    ),
                    child: const Text('Try Again'),
                  ),
                  const SizedBox(width: 10),
                  TextButton(
                    onPressed: () => Navigator.maybePop(context),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool isPassword = false,
    bool isRequired = true,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        validator: validator ??
            (value) {
              if (isRequired && (value == null || value.trim().isEmpty)) {
                return '$label is required';
              }
              return null;
            },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingScreen();
    }

    if (_error.isNotEmpty && !_isEditing) {
      return _buildErrorScreen();
    }

    final firstName = _deanData['first_name']?.toString() ?? 'Dean';
    final lastName = _deanData['last_name']?.toString() ?? 'User';
    final title = _deanData['title']?.toString() ?? 'Prof';
    final deanId =
        _deanData['dean_id']?.toString() ?? _currentDeanId ?? 'Unknown';
    final email = _deanData['email']?.toString() ?? '';
    final phone = _deanData['phone']?.toString() ?? '';
    final faculty = _deanData['faculty'] is Map
        ? _deanData['faculty']
        : {'name': 'Faculty', 'code': ''};
    final facultyName = faculty['name']?.toString() ?? 'Faculty';
    final facultyCode = faculty['code']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        centerTitle: true,
        actions: _isEditing
            ? [
                if (_isSaving)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                else
                  IconButton(
                    icon: const Icon(Icons.save),
                    onPressed: _saveProfile,
                    tooltip: 'Save Changes',
                  ),
                IconButton(
                  icon: const Icon(Icons.cancel),
                  onPressed: _cancelEdit,
                  tooltip: 'Cancel',
                ),
              ]
            : [
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () {
                    setState(() {
                      _isEditing = true;
                      _error = '';
                    });
                  },
                  tooltip: 'Edit Profile',
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadProfile,
                  tooltip: 'Refresh Profile',
                ),
              ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Profile Header
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: AppColors.primaryBlue.withOpacity(0.1),
                        child: Text(
                          '${firstName.isNotEmpty ? firstName[0] : 'D'}${lastName.isNotEmpty ? lastName[0] : 'U'}',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '$title $firstName $lastName',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        facultyName,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Dean ID: $deanId',
                        style: TextStyle(
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'DEAN',
                          style: TextStyle(
                            color: AppColors.primaryBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // EDIT MODE or VIEW MODE
              if (_isEditing) ...[
                // EDIT MODE
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Edit Personal Information',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // First Name
                        _buildTextField(
                          label: 'First Name',
                          controller: _firstNameController,
                          icon: Icons.person,
                          isRequired: true,
                        ),

                        // Last Name
                        _buildTextField(
                          label: 'Last Name',
                          controller: _lastNameController,
                          icon: Icons.person,
                          isRequired: true,
                        ),

                        // Email
                        _buildTextField(
                          label: 'Email',
                          controller: _emailController,
                          icon: Icons.email,
                          isRequired: true,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Email is required';
                            }
                            if (!value.contains('@') || !value.contains('.')) {
                              return 'Please enter a valid email';
                            }
                            return null;
                          },
                        ),

                        // Phone (optional)
                        _buildTextField(
                          label: 'Phone (Optional)',
                          controller: _phoneController,
                          icon: Icons.phone,
                          isRequired: false,
                          validator: (value) {
                            if (value != null && value.trim().isNotEmpty) {
                              if (value.trim().length < 9) {
                                return 'Phone number is too short';
                              }
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 20),

                        // Change Password Toggle
                        Row(
                          children: [
                            Checkbox(
                              value: _isChangingPassword,
                              onChanged: (value) {
                                setState(() {
                                  _isChangingPassword = value ?? false;
                                });
                              },
                            ),
                            const Text(
                              'Change Password',
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),

                        // Password Change Fields
                        if (_isChangingPassword) ...[
                          const SizedBox(height: 20),
                          const Text(
                            'Change Password',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Current Password
                          _buildTextField(
                            label: 'Current Password',
                            controller: _currentPasswordController,
                            icon: Icons.lock,
                            isPassword: true,
                            isRequired: _isChangingPassword,
                          ),

                          // New Password
                          _buildTextField(
                            label: 'New Password',
                            controller: _newPasswordController,
                            icon: Icons.lock_outline,
                            isPassword: true,
                            isRequired: _isChangingPassword,
                            validator: (value) {
                              if (_isChangingPassword &&
                                  (value == null || value.trim().isEmpty)) {
                                return 'New password is required';
                              }
                              if (value != null && value.trim().length < 6) {
                                return 'Password must be at least 6 characters';
                              }
                              return null;
                            },
                          ),

                          // Confirm Password
                          _buildTextField(
                            label: 'Confirm New Password',
                            controller: _confirmPasswordController,
                            icon: Icons.lock_reset,
                            isPassword: true,
                            isRequired: _isChangingPassword,
                            validator: (value) {
                              if (_isChangingPassword &&
                                  (value == null || value.trim().isEmpty)) {
                                return 'Please confirm your new password';
                              }
                              if (_isChangingPassword &&
                                  value != _newPasswordController.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                        ],

                        const SizedBox(height: 24),

                        // Error Message
                        if (_error.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.error_outline,
                                    size: 20, color: Colors.red.shade700),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _error,
                                    style:
                                        TextStyle(color: Colors.red.shade700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saveProfile,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: AppColors.primaryBlue,
                        ),
                        child: _isSaving
                            ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white),
                                  ),
                                  SizedBox(width: 10),
                                  Text('Saving...'),
                                ],
                              )
                            : const Text('Save Changes'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _cancelEdit,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: BorderSide(color: AppColors.primaryBlue),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                // VIEW MODE
                // Personal Information Card
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Personal Information',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.edit,
                                  color: AppColors.primaryBlue),
                              onPressed: () {
                                setState(() {
                                  _isEditing = true;
                                  _error = '';
                                });
                              },
                              tooltip: 'Edit Information',
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildInfoRow('First Name', firstName, Icons.person),
                        _buildInfoRow('Last Name', lastName, Icons.person),
                        _buildInfoRow('Title', title, Icons.work),
                        if (email.isNotEmpty)
                          _buildInfoRow('Email', email, Icons.email),
                        if (phone.isNotEmpty)
                          _buildInfoRow('Phone', phone, Icons.phone),
                        _buildInfoRow('Dean ID', deanId, Icons.badge),
                        _buildInfoRow('Faculty', facultyName, Icons.school),
                        if (facultyCode.isNotEmpty)
                          _buildInfoRow(
                              'Faculty Code', facultyCode, Icons.code),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Account Security Card
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Account Security',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),
                        ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child:
                                Icon(Icons.lock, color: AppColors.primaryBlue),
                          ),
                          title: const Text(
                            'Change Password',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: const Text(
                            'Update your account password',
                            style: TextStyle(fontSize: 13),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            setState(() {
                              _isEditing = true;
                              _isChangingPassword = true;
                              _error = '';
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Last Updated Info
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.update, size: 18, color: Colors.grey.shade600),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Profile last loaded',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Tap refresh to update information',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Refresh Button (only in view mode)
              if (!_isEditing)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _loadProfile,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh Profile Data'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.grey.shade200,
                      foregroundColor: Colors.black87,
                    ),
                  ),
                ),

              const SizedBox(height: 10),

              // Back Button
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.maybePop(context),
                  child: const Text('Back to Dashboard'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
