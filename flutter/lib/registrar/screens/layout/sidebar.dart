// lib/registrar/screens/layout/sidebar.dart - UPDATED
import 'package:catuc/homescreen/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RegistrarSidebar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onItemSelected;

  const RegistrarSidebar({
    super.key,
    required this.currentIndex,
    required this.onItemSelected,
  });

  @override
  State<RegistrarSidebar> createState() => _RegistrarSidebarState();
}

class _RegistrarSidebarState extends State<RegistrarSidebar> {
  final List<SidebarItem> _items = [
    SidebarItem(
      icon: Icons.dashboard_outlined,
      label: 'Dashboard',
      isActive: true,
    ),
    SidebarItem(
      icon: Icons.person_add_outlined,
      label: 'Student Requests',
    ),
    SidebarItem(
      icon: Icons.data_object_outlined,
      label: 'Data Management',
    ),
  ];

  void _onItemTap(int index) {
    widget.onItemSelected(index);
  }

  Future<void> _handleLogout() async {
    try {
      // Clear all shared preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      print('✅ Registrar logged out successfully');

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



  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.lightSurface,
      child: Column(
        children: [
          // Logo/Header Section
          Container(
            height: 120,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue,
              borderRadius: const BorderRadius.only(
                bottomRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                // Logo/Icon
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.school,
                    color: AppColors.primaryBlue,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Registrar',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Management System',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Navigation Items
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 16),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                return _SidebarTile(
                  item: item,
                  isSelected: widget.currentIndex == index,
                  onTap: () => _onItemTap(index),
                );
              },
            ),
          ),

          // Bottom Section (Logout/Help)
          Container(
            padding: const EdgeInsets.all(16),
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
                // Help
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.help_outline,
                    color: AppColors.lightTextSecondary,
                  ),
                  title: Text(
                    'Help & Support',
                    style: TextStyle(
                      color: AppColors.lightTextSecondary,
                      fontSize: 14,
                    ),
                  ),
                  onTap: () {},
                ),

                const SizedBox(height: 8),

                // Logout
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.logout,
                    color: Colors.red.shade400,
                  ),
                  title: Text(
                    'Logout',
                    style: TextStyle(
                      color: Colors.red.shade400,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _handleLogout();
                  },
                ),
              
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SidebarItem {
  final IconData icon;
  final String label;
  final bool isActive;
  final int? badgeCount;

  SidebarItem({
    required this.icon,
    required this.label,
    this.isActive = false,
    this.badgeCount,
  });
}

class _SidebarTile extends StatelessWidget {
  final SidebarItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _SidebarTile({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlue.withOpacity(0.1) : null,
          borderRadius: BorderRadius.circular(10),
          border: isSelected
              ? Border.all(
                  color: AppColors.primaryBlue.withOpacity(0.3),
                  width: 1,
                )
              : null,
        ),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Icon(
            item.icon,
            color: isSelected
                ? AppColors.primaryBlue
                : AppColors.lightTextSecondary,
          ),
          title: Text(
            item.label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected
                  ? AppColors.primaryBlue
                  : AppColors.lightTextPrimary,
            ),
          ),
          trailing: item.badgeCount != null
              ? Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryYellow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    item.badgeCount!.toString(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                )
              : null,
          onTap: onTap,
        ),
      ),
    );
  }
}
