// lib/registrar/registrar_home.dart - PC ONLY VERSION (min 600x600) - FIXED
import 'package:catuc/homescreen/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import './screens/dashboard_screen.dart';
import './screens/student_requests_screen.dart';
import './screens/data_management_screen.dart';

class RegistrarHome extends StatefulWidget {
  const RegistrarHome({super.key});

  @override
  State<RegistrarHome> createState() => _RegistrarHomeState();
}

class _RegistrarHomeState extends State<RegistrarHome> {
  int _currentIndex = 0;
  bool _sidebarOpen = true;

  void _changeScreen(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  Future<void> _handleLogout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Build the current screen
    Widget currentScreen;
    switch (_currentIndex) {
      case 0:
        currentScreen = DashboardScreen(
          currentScreenIndex: _currentIndex,
          onScreenChange: _changeScreen,
        );
        break;
      case 1:
        currentScreen = StudentRequestsScreen(
          currentScreenIndex: _currentIndex,
          onScreenChange: _changeScreen,
        );
        break;
      case 2:
        currentScreen = DataManagementScreen(
          currentScreenIndex: _currentIndex,
          onScreenChange: _changeScreen,
        );
        break;
      default:
        currentScreen = DashboardScreen(
          currentScreenIndex: _currentIndex,
          onScreenChange: _changeScreen,
        );
    }

    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      body: Container(
        constraints: const BoxConstraints(
          minWidth: 800,
          minHeight: 600,
        ),
        child: Row(
          children: [
            // Sidebar on LEFT - Fixed width
            Container(
              width: _sidebarOpen ? 250 : 60,
              color: AppColors.lightSurface,
              child: Column(
                children: [
                  // Sidebar Header with Logo
                  Container(
                    height: 80,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                    ),
                    child: Row(
                      children: [
                        if (_sidebarOpen)
                          Image.asset(
                            'assets/images/catuc_logo.png',
                            width: 40,
                            height: 40,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.school,
                                  color: AppColors.primaryBlue,
                                  size: 24,
                                ),
                              );
                            },
                          ),
                        if (_sidebarOpen) const SizedBox(width: 12),
                        if (_sidebarOpen)
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'CATUC',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  'Registrar Portal',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withOpacity(0.9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        IconButton(
                          icon: Icon(
                            _sidebarOpen ? Icons.arrow_back_ios : Icons.arrow_forward_ios,
                            color: Colors.white,
                            size: 18,
                          ),
                          onPressed: () {
                            setState(() {
                              _sidebarOpen = !_sidebarOpen;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  
                  Expanded(
                    child: _buildSidebarContent(),
                  ),
                  
                  // Bottom Section
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: Colors.grey.shade200,
                          width: 1,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          minLeadingWidth: 20,
                          leading: Icon(
                            Icons.help_outline,
                            color: AppColors.lightTextSecondary,
                            size: 18,
                          ),
                          title: _sidebarOpen
                              ? Text(
                                  'Help',
                                  style: TextStyle(
                                    color: AppColors.lightTextSecondary,
                                    fontSize: 13,
                                  ),
                                )
                              : null,
                          onTap: () {},
                        ),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          minLeadingWidth: 20,
                          leading: Icon(
                            Icons.logout,
                            color: Colors.red.shade400,
                            size: 18,
                          ),
                          title: _sidebarOpen
                              ? Text(
                                  'Logout',
                                  style: TextStyle(
                                    color: Colors.red.shade400,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                )
                              : null,
                          onTap: _handleLogout,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // Vertical Divider
            Container(
              width: 1,
              color: Colors.grey.shade300,
            ),
            
            // Main Content Area - This needs to be the parent of the Expanded widget
            Expanded(
              child: Container(
                constraints: const BoxConstraints(
                  minWidth: 600,
                  minHeight: 600,
                ),
                child: currentScreen, // This will contain the RegistrarLayout
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarContent() {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        _buildSidebarItem(
          icon: Icons.dashboard_outlined,
          label: 'Dashboard',
          index: 0,
        ),
        _buildSidebarItem(
          icon: Icons.person_add_outlined,
          label: 'Student Requests',
          index: 1,
        ),
        _buildSidebarItem(
          icon: Icons.data_object_outlined,
          label: 'Data Management',
          index: 2,
        ),
      ],
    );
  }

  Widget _buildSidebarItem({
    required IconData icon,
    required String label,
    required int index,
    int? badgeCount,
  }) {
    final isSelected = _currentIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlue.withOpacity(0.1) : null,
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(
                  color: AppColors.primaryBlue.withOpacity(0.3),
                  width: 1,
                )
              : null,
        ),
        child: ListTile(
          contentPadding: EdgeInsets.symmetric(
            horizontal: _sidebarOpen ? 12 : 8,
            vertical: 8,
          ),
          minLeadingWidth: 20,
          leading: Icon(
            icon,
            color: isSelected ? AppColors.primaryBlue : AppColors.lightTextSecondary,
            size: 20,
          ),
          title: _sidebarOpen
              ? Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? AppColors.primaryBlue : AppColors.lightTextPrimary,
                  ),
                )
              : null,
          trailing: _sidebarOpen && badgeCount != null
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryYellow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badgeCount.toString(),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                )
              : null,
          onTap: () => _changeScreen(index),
        ),
      ),
    );
  }
}