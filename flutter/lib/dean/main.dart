import 'package:catuc/dean/screens/announcement_screen.dart';
import 'package:catuc/dean/screens/dean_dashboard_screen.dart';
import 'package:catuc/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/dean/screens/students_screen.dart';
import 'package:catuc/dean/screens/teachers_screen.dart';
import 'package:catuc/dean/screens/courses_screen.dart';
import 'package:catuc/dean/screens/timetable_screen.dart';
import 'package:catuc/dean/screens/profile_screen.dart';
import 'package:catuc/dean/services/dean_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:catuc/homescreen/login_screen.dart'; // Add this import

void main() {
  runApp(const DeanApp());
}

class DeanApp extends StatelessWidget {
  const DeanApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dean Portal - CATUC',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: AppColors.primaryBlue,
        scaffoldBackgroundColor: AppColors.lightBackground,
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 2,
          centerTitle: true,
        ),
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          selectedItemColor: AppColors.primaryBlue,
          unselectedItemColor: AppColors.lightTextSecondary,
          type: BottomNavigationBarType.fixed,
          showUnselectedLabels: true,
        ),
      ),
      darkTheme: ThemeData(
        primaryColor: AppColors.primaryBlue,
        scaffoldBackgroundColor: AppColors.darkBackground,
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.darkSurface,
          foregroundColor: AppColors.darkTextPrimary,
          elevation: 2,
          centerTitle: true,
        ),
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: AppColors.darkSurface,
          selectedItemColor: AppColors.primaryYellow,
          unselectedItemColor: AppColors.darkTextSecondary,
          type: BottomNavigationBarType.fixed,
          showUnselectedLabels: true,
        ),
      ),
      home: const DeanHomePage(),
    );
  }
}

class DeanHomePage extends StatefulWidget {
  const DeanHomePage({Key? key}) : super(key: key);

  @override
  State<DeanHomePage> createState() => _DeanHomePageState();
}

class _DeanHomePageState extends State<DeanHomePage> {
  int _selectedIndex = 0;
  final DeanApiService _apiService = DeanApiService();

  Map<String, dynamic> _deanData = {};
  bool _isLoading = true;
  String _error = '';
  String? _currentDeanId;

  @override
  void initState() {
    super.initState();
    _validateAndLoadData();
  }

  Future<void> _validateAndLoadData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = '';
      });

      print('🔍 Validating user and loading dean data...');

      // Check if user is a dean
      final isDean = await _apiService.isCurrentUserDean();
      if (!isDean) {
        throw Exception('User is not a dean. Please login as a dean.');
      }

      // Get current dean ID
      final deanId = await _apiService.getCurrentDeanId();
      if (deanId == null) {
        throw Exception('Dean ID not found. Please login again.');
      }

      _currentDeanId = deanId;
      print('✅ User validated as dean: $_currentDeanId');

      // Load dean profile data
      final deanProfile = await _apiService.getDeanProfile(_currentDeanId!);

      setState(() {
        _deanData = deanProfile;
        _isLoading = false;
      });

      print('✅ Dean data loaded successfully for: $_currentDeanId');
    } catch (e) {
      print('❌ Error loading dean data: $e');
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

Future<void> _handleLogout() async {
  try {
    // Use AuthService to logout (clears FlutterSecureStorage)
    final authService = AuthService();
    await authService.logout();

    print('✅ Dean logged out successfully');

    // Navigate to LoginScreen
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false, // Remove all routes from stack
    );
  } catch (e) {
    print('❌ Logout error: $e');
    // Even if there's an error, still try to navigate to login
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }
}

  Widget _buildLoadingScreen() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              color: AppColors.primaryBlue,
            ),
            const SizedBox(height: 20),
            const Text(
              'Loading Dean Portal...',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (_currentDeanId != null) ...[
              const SizedBox(height: 10),
              Text(
                'Dean ID: $_currentDeanId',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dean Portal'),
        automaticallyImplyLeading: false,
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
                'Access Denied',
                style: TextStyle(
                  fontSize: 24,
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
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _handleLogout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Go to Login',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingScreen();
    }

    if (_error.isNotEmpty) {
      return _buildErrorScreen();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dean Portal'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _validateAndLoadData,
            tooltip: 'Refresh Data',
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: _getScreenForIndex(_selectedIndex),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex > 5 ? 0 : _selectedIndex,
        selectedItemColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.primaryYellow
            : AppColors.primaryBlue,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.school),
            label: 'Students',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Teachers',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book),
            label: 'Courses',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: 'Timetable',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.announcement),
            label: 'Announcements',
          ),
        ],
      ),
    );
  }

  Widget _getScreenForIndex(int index) {
    switch (index) {
      case 0:
        return const DashboardScreen();
      case 1:
        return const StudentsScreen();
      case 2:
        return const TeachersScreen();
      case 3:
        return const CoursesScreen();
      case 4:
        return const TimetableScreen();
      case 5:
        return const AnnouncementsScreen();
      default:
        return const DashboardScreen();
    }
  }

  Widget _buildDrawer() {
    final firstName = _deanData['first_name']?.toString() ?? 'Dean';
    final lastName = _deanData['last_name']?.toString() ?? 'User';
    final title = _deanData['title']?.toString() ?? 'Prof';
    final faculty = _deanData['faculty'] is Map
        ? _deanData['faculty']
        : {'name': 'Faculty', 'code': ''};
    final facultyName = faculty['name']?.toString() ?? 'Faculty';

    return Drawer(
      child: Column(
        children: [
          // Fixed height header - NOT flexible
          Container(
            height: 200, // Fixed height
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryBlue,
                  AppColors.primaryBlue.withOpacity(0.8),
                ],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  CircleAvatar(
                    radius: 35,
                    backgroundColor: Colors.white,
                    child: Text(
                      '${firstName.isNotEmpty ? firstName[0] : 'D'}${lastName.isNotEmpty ? lastName[0] : 'U'}',
                      style: TextStyle(
                        fontSize: 28,
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    '$title $firstName $lastName',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Dean of $facultyName',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),

          // Menu items section - This needs to be flexible
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDrawerItem(
                    Icons.dashboard,
                    'Dashboard',
                    0,
                    isSelected: _selectedIndex == 0,
                  ),
                  _buildDrawerItem(
                    Icons.school,
                    'Students',
                    1,
                    isSelected: _selectedIndex == 1,
                  ),
                  _buildDrawerItem(
                    Icons.people,
                    'Teachers',
                    2,
                    isSelected: _selectedIndex == 2,
                  ),
                  _buildDrawerItem(
                    Icons.menu_book,
                    'Courses',
                    3,
                    isSelected: _selectedIndex == 3,
                  ),
                  _buildDrawerItem(
                    Icons.calendar_today,
                    'Timetable',
                    4,
                    isSelected: _selectedIndex == 4,
                  ),
                  _buildDrawerItem(
                    Icons.announcement,
                    'Announcements',
                    5,
                    isSelected: _selectedIndex == 5,
                  ),

                  const Divider(height: 20, thickness: 1),

                  // Profile Section
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.person,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                    title: const Text(
                      'Profile',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ProfileScreen(),
                        ),
                      ).then((_) {
                        // Refresh data when returning from profile
                        _validateAndLoadData();
                      });
                    },
                  ),

                  // Logout Section
                  const Divider(height: 20, thickness: 1),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.logout,
                        color: Colors.red,
                      ),
                    ),
                    title: const Text(
                      'Logout',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: Colors.red,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _handleLogout();
                    },
                  ),

                  // App Info - At the bottom
                  Container(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CATUC',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Version 1.0.0',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (_currentDeanId != null)
                          Text(
                            'ID: $_currentDeanId',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[500],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10), // Add padding at the bottom
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(
    IconData icon,
    String title,
    int index, {
    required bool isSelected,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryBlue.withOpacity(0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: isSelected ? AppColors.primaryBlue : Colors.grey[600],
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? AppColors.primaryBlue : Colors.black87,
        ),
      ),
      trailing: isSelected
          ? Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.primaryBlue,
                shape: BoxShape.circle,
              ),
            )
          : null,
      selected: isSelected,
      onTap: () {
        Navigator.pop(context);
        _onItemTapped(index);
      },
    );
  }
}
