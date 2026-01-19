// lib/student/screens/bottom_nav.dart
import 'package:catuc/social/screens/social_feed_screen.dart';
import 'package:catuc/student/screens/courses/courses_screen.dart';
import 'package:catuc/student/screens/messages/message_home.dart';
import 'package:catuc/student/screens/profile_screen_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';

import '../screens/home_screen.dart';

class BottomNav extends StatefulWidget {
  const BottomNav({super.key});

  @override
  State<BottomNav> createState() => _BottomNavState();
}

class _BottomNavState extends State<BottomNav> {
  int currentIndex = 0;

  final List<_NavItem> items = const [
    _NavItem(icon: Icons.home_rounded, label: 'Home'),
    _NavItem(icon: Icons.school, label: 'Courses'),
    _NavItem(icon: Icons.people_alt_rounded, label: 'Social'),
    _NavItem(icon: Icons.chat_bubble_outline_rounded, label: 'Messages'),
    _NavItem(icon: Icons.person_outline_rounded, label: 'Profile'),
  ];

  // Use ProfileScreenWrapper instead of ProfileScreen
  final List<Widget> screens = [
    const HomeScreen(),
    const CoursesScreen(),
    const SocialFeedScreen(),
    const MessagesHome(), // Replace placeholder with our messaging system
    const ProfileScreenWrapper(), // Changed to wrapper
  ];

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).padding.bottom;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      // IndexedStack keeps the state of your screens (scroll position, etc.)
      body: IndexedStack(index: currentIndex, children: screens),
      bottomNavigationBar: Container(
        height: 60 + bottomInset,
        padding: EdgeInsets.only(bottom: bottomInset),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withOpacity(0.5)
                  : Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: List.generate(items.length, (index) {
            final bool isActive = currentIndex == index;

            return Expanded(
              child: InkWell(
                onTap: () => setState(() => currentIndex = index),
                splashColor: AppColors.primaryBlue.withOpacity(0.1),
                highlightColor: Colors.transparent,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.primaryBlue.withOpacity(0.12)
                        : Colors.transparent,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        items[index].icon,
                        size: isActive ? 26 : 24,
                        color: isActive
                            ? AppColors.primaryBlue
                            : (isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[index].label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isActive ? FontWeight.w600 : FontWeight.w500,
                          color: isActive
                              ? AppColors.primaryBlue
                              : (isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}
