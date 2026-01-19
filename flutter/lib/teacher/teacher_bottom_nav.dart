import 'package:catuc/student/screens/messages/message_home.dart';
import 'package:catuc/student/screens/social/social_feed_screen.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../Teacher/screens/teacher_home_screen.dart';
import '../Teacher/screens/course/course_list_screen.dart';
import '../Teacher/screens/profile/teacher_profile_screen.dart';

// import '../Teacher/screens/teacher_home_screen.dart';
// We'll create this
// import '../screens/teachers/teacher_courses_screen.dart'; // We'll create this
// import '../screens/teachers/teacher_schedule_screen.dart'; // We'll create this
// import '../screens/messages/messages_home.dart'; // Reuse messaging
// import '../screens/teachers/teacher_profile_screen.dart'; // Teacher-specific profile

class TeacherBottomNav extends StatefulWidget {
  const TeacherBottomNav({super.key});

  @override
  State<TeacherBottomNav> createState() => _TeacherBottomNavState();
}

class _TeacherBottomNavState extends State<TeacherBottomNav> {
  int currentIndex = 0;

  // Teacher-specific navigation items
  final List<_NavItem> items = const [
    _NavItem(icon: Icons.dashboard_rounded, label: 'Dashboard'),
    _NavItem(icon: Icons.class_rounded, label: 'My Courses'),
    _NavItem(icon: Icons.people, label: 'Social'),
    _NavItem(icon: Icons.chat_bubble_outline_rounded, label: 'Messages'),
    _NavItem(icon: Icons.person_outline_rounded, label: 'Profile'),
  ];

  // Teacher-specific screens (we'll create these)
  final List<Widget> screens = [
    const TeacherHomeScreen(), // Teacher dashboard
    CourseListScreen(), // Teacher's courses
    const SocialFeedScreen(), // Teacher's schedule
    const MessagesHome(),  // Reuse messaging
    const TeacherProfileScreen(), // Teacher profile
  ];

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).padding.bottom;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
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
          border: Border(
            top: BorderSide(
              color: isDark
                  ? AppColors.darkSurface.withOpacity(0.3)
                  : Colors.grey.shade200,
              width: 0.5,
            ),
          ),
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
                      // Icon with potential badge (for notifications)
                      Stack(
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
                          // Notification badge for Messages tab
                          if (index == 3) // Messages tab
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[index].label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isActive
                              ? FontWeight.w600
                              : FontWeight.w500,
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

// Placeholder screens (we'll create proper ones later)
class TeacherCoursesScreen extends StatelessWidget {
  const TeacherCoursesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBar: AppBar(title: const Text('My Courses')),
      body: const Center(child: Text('Teacher Courses Screen - Coming Soon')),
    );
  }
}

class TeacherScheduleScreen extends StatelessWidget {
  const TeacherScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBar: AppBar(title: const Text('Schedule')),
      body: const Center(child: Text('Teacher Schedule Screen - Coming Soon')),
    );
  }
}
