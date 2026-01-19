import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:bitsdojo_window/bitsdojo_window.dart';
import 'dart:io';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

// Theme
import 'theme/app_colors.dart';

// Screens
import 'homescreen/welcome.dart';
import 'homescreen/login_screen.dart';
import 'homescreen/register.dart';

// Navigation
import 'student/widgets/bottom_nav.dart';
import 'package:catuc/teacher/teacher_bottom_nav.dart' as teacher;
import 'package:catuc/dean/main.dart' as dean;
import 'package:catuc/registrar/registrar_home.dart' as reg;

// Services
import 'services/offline_storage_service.dart';
import 'services/auth_service.dart';

// Providers
import 'providers/post_provider.dart';
import 'providers/user_provider.dart';
import 'providers/live_stream_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive for offline storage
  await Hive.initFlutter();
  await OfflineStorageService.init();

  // Set system UI overlays
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
      statusBarColor: Colors.transparent,
      statusBarBrightness: Brightness.dark,
    ),
  );

  runApp(const MyApp());

  // ✅ Enforce minimum window size (desktop only)
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    doWhenWindowReady(() {
      const minSize = Size(800, 600);
      appWindow.minSize = minSize;
      appWindow.size = minSize;
      appWindow.alignment = Alignment.center;
      appWindow.show();
    });
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => PostProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => LiveStreamProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'CATUC Portal',
        theme: ThemeData(
          brightness: Brightness.light,
          scaffoldBackgroundColor: AppColors.lightBackground,
          primaryColor: AppColors.primaryBlue,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: AppColors.lightTextPrimary),
            titleTextStyle: TextStyle(
              color: AppColors.lightTextPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          textTheme: const TextTheme(
            bodyLarge: TextStyle(color: AppColors.lightTextPrimary),
            bodyMedium: TextStyle(color: AppColors.lightTextSecondary),
          ),
          colorScheme: const ColorScheme.light(
            primary: AppColors.primaryBlue,
            secondary: AppColors.primaryYellow,
            surface: AppColors.lightSurface,
            onPrimary: Colors.white,
            onSecondary: Colors.white,
            onSurface: AppColors.lightTextPrimary,
          ),
        ),
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AppColors.darkBackground,
          primaryColor: AppColors.primaryBlue,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: AppColors.darkTextPrimary),
            titleTextStyle: TextStyle(
              color: AppColors.darkTextPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          textTheme: const TextTheme(
            bodyLarge: TextStyle(color: AppColors.darkTextPrimary),
            bodyMedium: TextStyle(color: AppColors.darkTextSecondary),
          ),
          colorScheme: const ColorScheme.dark(
            primary: AppColors.primaryBlue,
            secondary: AppColors.primaryYellow,
            surface: AppColors.darkSurface,
            onPrimary: Colors.white,
            onSecondary: Colors.white,
            onSurface: AppColors.darkTextPrimary,
          ),
        ),
        themeMode: ThemeMode.system,
        home: const AuthWrapper(),
        routes: {
          '/welcome': (context) => const WelcomeScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/student': (context) => const BottomNav(),
          '/teacher': (context) => teacher.TeacherBottomNav(),
          '/dean': (context) => dean.DeanApp(),
          '/registrar': (context) => reg.RegistrarHome(),
        },
      ),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _initializing = true;
  bool _isLoggedIn = false;
  String? _userRole;

  @override
  void initState() {
    super.initState();
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      
      // Initialize auth service
      await authService.initialize();
      
      // Check if user is logged in
      _isLoggedIn = await authService.isLoggedIn();
      
      // Get user role if logged in
      if (_isLoggedIn) {
        _userRole = await authService.getRole();
        print('🔑 User already logged in with role: $_userRole');
        
        // Verify token exists
        final token = await authService.getToken();
        if (token != null) {
          print('✅ Token found (first 20 chars): ${token.substring(0, token.length > 20 ? 20 : token.length)}...');
        }
        
        // Load current user data for the app
        await authService.loadCurrentUser();
      } else {
        print('ℹ️ No user logged in');
      }
    } catch (e) {
      print('❌ Error initializing auth: $e');
      _isLoggedIn = false;
    }
    
    setState(() {
      _initializing = false;
    });
  }

  Widget _getHomeScreen() {
    if (!_isLoggedIn) {
      return const WelcomeScreen();
    }

    // Navigate based on role
    switch (_userRole) {
      case 'student':
        return const BottomNav();
      case 'teacher':
        return teacher.TeacherBottomNav();
      case 'dean':
        return dean.DeanApp();
      case 'stud_affairs':
      case 'registrar':
        return reg.RegistrarHome();
      default:
        print('⚠️ Unknown role: $_userRole, showing WelcomeScreen');
        return const WelcomeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_initializing) {
      return _buildSplashScreen();
    }

    return _getHomeScreen();
  }

  Widget _buildSplashScreen() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App logo
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.primaryBlue,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.school,
                size: 50,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'CATUC Portal',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryBlue,
              ),
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(),
            const SizedBox(height: 10),
            const Text(
              'Checking authentication...',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}