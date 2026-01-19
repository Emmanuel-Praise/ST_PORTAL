import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/dean/main.dart' as dean;
import 'package:catuc/registrar/registrar_home.dart' as reg;
import 'package:catuc/services/auth_service.dart';
import 'package:catuc/teacher/teacher_bottom_nav.dart' as teacher;
import './utils/helpers.dart';
import './widgets/custom_field.dart';
import './widgets/custom_button.dart';
import 'package:catuc/student/widgets/bottom_nav.dart' as student_nav;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _welcomeMessage;
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (args != null && args['message'] != null) {
        setState(() {
          _welcomeMessage = args['message'];
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          Helpers.showSnackBar(context, _welcomeMessage!);
        });
      }
    });
  }

  Future<void> _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      print('📡 Attempting unified login...');
      print('👤 Identifier: ${_identifierController.text.trim()}');

      try {
        final result = await _authService.unifiedLogin(
          _identifierController.text.trim(),
          _passwordController.text,
        );

        setState(() => _isLoading = false);

        if (result != null && result['token'] != null) {
          print('🎉 Login successful!');
          print(
              '🔑 Token: ${result['token'].substring(0, result['token'].length > 20 ? 20 : result['token'].length)}...');
          print('👤 Role: ${result['user']['role']}');
          print('📝 Matric (for messaging): ${result['user']['matric']}');

          final role = result['user']['role'];
          _navigateBasedOnRole(role);
        } else {
          final error = _authService.error ?? 'Login failed';
          print('❌ Login failed: $error');
          Helpers.showSnackBar(context, error, isError: true);
        }
      } catch (e) {
        setState(() => _isLoading = false);
        print('❌ Login error: $e');
        Helpers.showSnackBar(context, 'Login error: ${e.toString()}',
            isError: true);
      }
    }
  }

  void _navigateBasedOnRole(String role) {
    _authService.clearError();

    switch (role) {
      case 'student':
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => student_nav.BottomNav()),
          (route) => false,
        );
        break;

      case 'teacher':
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => teacher.TeacherBottomNav()),
          (route) => false,
        );
        break;

      case 'dean':
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => dean.DeanApp()),
          (route) => false,
        );
        break;

      case 'stud_affairs':
      case 'registrar':
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => reg.RegistrarHome()),
          (route) => false,
        );
        break;

      default:
        Helpers.showSnackBar(context, 'Unknown role: $role', isError: true);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLargeScreen = screenWidth > 768;
    final maxWidth = isLargeScreen ? 500.0 : double.infinity;

    return Scaffold(
      body: Container(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkBackground
            : AppColors.lightBackground,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Back button with proper navigation to welcome screen
                    Align(
                      alignment: Alignment.topLeft,
                      child: IconButton(
                        onPressed: () {
                          // FIX: Navigate to welcome screen using pushNamedAndRemoveUntil
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/welcome',
                            (route) => false,
                          );
                        },
                        icon: Icon(
                          Icons.arrow_back,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Logo Section
                    _buildLogoSection(),

                    const SizedBox(height: 30),

                    // Header
                    Text(
                      'CATUC Portal Login',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkTextPrimary
                            : AppColors.lightTextPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Login with your Matricule, Staff ID, or Admin Username',
                      style: TextStyle(
                        fontSize: 15,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 30),

                    // Login Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkSurface
                            : AppColors.lightSurface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            // Login Instructions
                            Container(
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(bottom: 20),
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlue.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppColors.primaryBlue.withOpacity(0.2),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        color: AppColors.primaryBlue,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Login Instructions',
                                        style: TextStyle(
                                          color: AppColors.primaryBlue,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  _buildInstructionItem(
                                      '• Students: Use your matricule number'),
                                  _buildInstructionItem(
                                      '• Other Users will use thier Special ID'),
                                ],
                              ),
                            ),

                            // Identifier Field
                            CustomField(
                              controller: _identifierController,
                              label: 'Identifier',
                              hintText: 'Enter your ID',
                              keyboardType: TextInputType.text,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Identifier is required';
                                }
                                return null;
                              },
                              prefixIcon: const Icon(Icons.person, size: 20),
                            ),
                            const SizedBox(height: 16),

                            // Password Field
                            CustomField(
                              controller: _passwordController,
                              label: 'Password',
                              hintText: 'Enter your password',
                              obscureText: _obscurePassword,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Password is required';
                                }
                                return null;
                              },
                              prefixIcon: const Icon(Icons.lock, size: 20),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: AppColors.primaryBlue,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                            ),

                            const SizedBox(height: 10),

                            // Forgot Password
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () {
                                  Helpers.showSnackBar(
                                    context,
                                    'Please check your email or contact administration',
                                  );
                                },
                                child: Text(
                                  'Forgot Password?',
                                  style: TextStyle(
                                    color: AppColors.primaryBlue,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Login Button
                            SizedBox(
                              width: double.infinity,
                              child: CustomButton(
                                text: 'Login',
                                onPressed: _login,
                                isLoading: _isLoading,
                                backgroundColor: AppColors.primaryBlue,
                                textColor: Colors.white,
                              ),
                            ),

                            const SizedBox(height: 30),

                            // Student Registration Section
                            const Divider(),
                            const SizedBox(height: 20),

                            Column(
                              children: [
                                Text(
                                  'Student without account?',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextButton(
                                  onPressed: () {
                                    Navigator.pushNamedAndRemoveUntil(
                                      context,
                                      '/welcome',
                                      (route) => false,
                                    );
                                  },
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.person_add,
                                        color: AppColors.primaryBlue,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Register here',
                                        style: TextStyle(
                                          color: AppColors.primaryBlue,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 40),

                    // Footer
                    Column(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(25),
                            child: Image.asset(
                              'assets/images/catuc_logo.png',
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  Center(
                                child: Icon(
                                  Icons.school,
                                  color: AppColors.primaryBlue,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'CATUC University Bamenda',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '© 2026 All rights reserved',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).brightness ==
                                    Brightness.dark
                                ? AppColors.darkTextSecondary.withOpacity(0.5)
                                : AppColors.lightTextSecondary.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoSection() {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'assets/images/catuc_logo.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Center(
                child: Icon(
                  Icons.school,
                  size: 50,
                  color: AppColors.primaryBlue,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Welcome Back',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryBlue,
          ),
        ),
      ],
    );
  }

  Widget _buildInstructionItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.darkTextSecondary
              : AppColors.lightTextSecondary,
        ),
      ),
    );
  }
}
