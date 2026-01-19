// lib/student/screens/profile_screen_wrapper.dart - UPDATED
import 'package:catuc/homescreen/login_screen.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:catuc/services/auth_service.dart';
import 'profile_screen.dart';

class ProfileScreenWrapper extends StatefulWidget {
  const ProfileScreenWrapper({super.key});

  @override
  State<ProfileScreenWrapper> createState() => _ProfileScreenWrapperState();
}

class _ProfileScreenWrapperState extends State<ProfileScreenWrapper> {
  String? _matricule;
  bool _isLoading = true;
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      // Check if user is logged in
      final isLoggedIn = await _authService.isLoggedIn();
      
      if (!isLoggedIn) {
        print('❌ User not logged in, redirecting to login...');
        _redirectToLogin();
        return;
      }
      
      // Get the current user
      await _authService.loadCurrentUser();
      final currentUser = _authService.currentUser;
      
      if (currentUser != null) {
        // Get matricule based on role
        final role = currentUser['role'];
        final matric = currentUser['matric'];
        
        print('✅ User role: $role');
        print('✅ User matric: $matric');
        print('✅ Full user data: $currentUser');
        
        // For profile screen, we need the original identifier
        // This depends on your backend API expectations
        if (role == 'student') {
          // Try to get the original matricule
          _matricule = matric;
        } else if (role == 'teacher' || role == 'dean') {
          // For teachers/deans, profile might not be available
          // or might use different endpoint
          print('⚠️ Profile screen may not be available for $role');
          _matricule = matric; // Use what's available
        }
        
        if (_matricule == null || _matricule!.isEmpty) {
          // Try to get user identifier as fallback
          _matricule = await _authService.getUserIdentifier();
        }
        
        print('✅ Final matricule for profile: $_matricule');
      }
      
      setState(() {
        _isLoading = false;
      });
      
    } catch (e) {
      print('❌ Error loading user data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _redirectToLogin() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    });
  }

  Future<void> _handleLogout() async {
    try {
      await _authService.logout();
      print('✅ User logged out successfully');

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      print('❌ Logout error: $e');
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkBackground
            : AppColors.lightBackground,
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_matricule == null || _matricule!.isEmpty) {
      return Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkBackground
            : AppColors.lightBackground,
        appBar: AppBar(
          title: const Text('Profile'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Colors.orange,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Profile Not Available',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Profile feature is currently available only for students.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: const Text('Go Back'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ProfileScreen(
      matricule: _matricule!,
      onLogout: _handleLogout,
    );
  }
}