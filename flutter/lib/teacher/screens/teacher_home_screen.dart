import 'package:catuc/teacher/screens/assignmnets/assignment_list_screen.dart';
import 'package:catuc/teacher/screens/extra/teacher_activities_main_screen.dart';
import 'package:catuc/teacher/screens/extra/teacher_activities_screen.dart';
import 'package:catuc/teacher/screens/extra/teacher_courses_screen.dart'
    show TeacherCoursesScreen;
import 'package:catuc/teacher/screens/extra/teacher_notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/teacher/serivices/api_service.dart';
import 'package:catuc/services/auth_service.dart';

class TeacherHomeScreen extends StatefulWidget {
  const TeacherHomeScreen({super.key});

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  late ApiService _apiService;
  late AuthService _authService;
  Map<String, dynamic>? _dashboardData;
  bool _isLoading = true;
  String _error = '';
  String? _teacherId;

  @override
  void initState() {
    super.initState();
    _apiService = ApiService();
    _authService = AuthService();
    _getTeacherIdAndLoadData();
  }

  Future<void> _getTeacherIdAndLoadData() async {
    try {
      _teacherId = await _authService.getMatricForMessaging();
      print('👨‍🏫 Teacher ID from auth: $_teacherId');

      if (_teacherId == null || _teacherId!.isEmpty) {
        setState(() {
          _error = 'Teacher ID not found. Please login again.';
          _isLoading = false;
        });
        return;
      }

      await _loadDashboardData();
    } catch (e) {
      setState(() {
        _error = 'Error getting teacher ID: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final response = await _apiService.getTeacherDashboard(_teacherId!);

      if (response['success'] == true) {
        final data = response['data'];
        
        // Filter today's classes to only show classes for current day
        final todayClasses = data['today_classes'] ?? [];
        final filteredTodayClasses = _filterTodayClasses(todayClasses);
        
        setState(() {
          _dashboardData = {
            ...data,
            'today_classes': filteredTodayClasses,
          };
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['error'] ?? 'Failed to load dashboard data';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Connection error: $e';
        _isLoading = false;
      });
    }
  }

  // Filter today's classes to only show classes for the current day
  List<Map<String, dynamic>> _filterTodayClasses(List<dynamic> classes) {
    final today = DateTime.now();
    final todayDayName = _getDayName(today.weekday);
    
    return classes.where((course) {
      final courseDay = course['day_of_week']?.toString().toLowerCase();
      return courseDay == todayDayName.toLowerCase();
    }).toList().cast<Map<String, dynamic>>();
  }

  // Get day name from weekday number (1=Monday, 7=Sunday)
  String _getDayName(int weekday) {
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[weekday - 1];
  }

  // Callback function when activities are modified
  void _onActivityChanged() {
    print('🔄 Refreshing dashboard due to activity change');
    _loadDashboardData();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: _isLoading
          ? _buildLoading()
          : _error.isNotEmpty
              ? _buildError()
              : _dashboardData == null
                  ? _buildEmpty()
                  : _buildDashboard(context),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            'Loading teacher dashboard...',
            style: TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 60, color: Colors.red),
          SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _error,
              style: TextStyle(fontSize: 16, color: Colors.red),
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadDashboardData,
            child: Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_outline, size: 60, color: Colors.blue),
          SizedBox(height: 16),
          Text(
            'Teacher ID: $_teacherId',
            style: TextStyle(fontSize: 16),
          ),
          SizedBox(height: 8),
          Text(
            'No dashboard data available',
            style: TextStyle(fontSize: 16),
          ),
          SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadDashboardData,
            child: Text('Load Dashboard'),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stats = _dashboardData!['stats'] ?? {};
    final teacher = _dashboardData!['teacher'] ?? {};
    final todayClasses = _dashboardData!['today_classes'] ?? [];
    final deanAnnouncements = _dashboardData!['dean_announcements'] ?? [];
    final myActivities = _dashboardData!['my_activities'] ?? [];

    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 120,
            floating: true,
            pinned: true,
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            elevation: 4,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 16, bottom: 16),
              title: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getGreeting(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    teacher['full_name'] ?? 'Teacher',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              // Refresh button
              IconButton(
                icon: Icon(Icons.refresh),
                onPressed: _loadDashboardData,
                tooltip: 'Refresh dashboard',
              ),
              // Notifications button with badge
              Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    onPressed: () {
                      _openNotificationsScreen(context);
                    },
                  ),
                  if ((stats['notifications'] ?? 0) > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          (stats['notifications'] ?? 0).toString(),
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          SliverList(
            delegate: SliverChildListDelegate([
              // ALL 3 STAT CARDS IN ONE ROW
              _buildHorizontalStatsRow(context, stats),
              const SizedBox(height: 16),

              // Quick Actions
              _buildQuickActionsSection(context),
              const SizedBox(height: 16),

              // Today's Classes
              _buildSectionHeader(
                context: context,
                title: "Today's Classes",
                subtitle: "(${_getDayName(DateTime.now().weekday)})",
                trailing: Container(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _formatDate(DateTime.now()),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              
              if (todayClasses.isNotEmpty) 
                ...todayClasses.map((course) => _buildCourseCard(course, isDark)),
              if (todayClasses.isEmpty)
                _buildNoClassesTodayCard(isDark),
              
              const SizedBox(height: 16),

              // Dean's Announcements
              if (deanAnnouncements.isNotEmpty) ...[
                _buildSectionHeader(
                  context: context,
                  title: "Dean's Announcements",
                ),
                const SizedBox(height: 8),
                ...deanAnnouncements
                    .map((ann) => _buildAnnouncementCard(ann, isDark)),
                const SizedBox(height: 16),
              ],

              // My Activities
              if (myActivities.isNotEmpty) ...[
                _buildSectionHeader(
                  context: context,
                  title: "My Activities",
                  trailing: IconButton(
                    icon: Icon(Icons.refresh, size: 18),
                    onPressed: _loadDashboardData,
                  ),
                ),
                const SizedBox(height: 8),
                ...myActivities
                    .map((activity) => _buildActivityCard(activity, isDark)),
                const SizedBox(height: 40),
              ],

              // Add some extra padding at the bottom for safe area
              SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildNoClassesTodayCard(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.05) : Colors.grey.shade100,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              Icons.school_outlined,
              size: 48,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            Text(
              'No Classes Today',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You have no classes scheduled for today.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white60 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHorizontalStatsRow(
      BuildContext context, Map<String, dynamic> stats) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;

    // Calculate card width - 3 cards now
    final cardWidth = (screenWidth - 40) / 3; // 16px margins + 4px spacing * 2

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      height: 85,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildCompactStatCard(
            width: cardWidth,
            title: 'Notifications',
            count: stats['notifications'] ?? 0,
            icon: Icons.notifications_outlined,
            color: Colors.blue,
            isDark: isDark,
            onTap: () => _openNotificationsScreen(context),
          ),
          SizedBox(width: 4),
          _buildCompactStatCard(
            width: cardWidth,
            title: 'Activities',
            count: stats['activities'] ?? 0,
            icon: Icons.sports_soccer_outlined,
            color: Colors.green,
            isDark: isDark,
            onTap: () => _openActivitiesMainScreen(context),
          ),
          SizedBox(width: 4),
          _buildCompactStatCard(
            width: cardWidth,
            title: 'Courses',
            count: stats['courses'] ?? 0,
            icon: Icons.class_outlined,
            color: Colors.orange,
            isDark: isDark,
            onTap: () => _openCoursesScreen(context),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactStatCard({
    required double width,
    required String title,
    required int count,
    required IconData icon,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: 85,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black12 : Colors.grey.shade200,
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Icon with badge
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: color, size: 16),
                  ),
                  if (count > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                isDark ? AppColors.darkSurface : Colors.white,
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            count > 9 ? '9+' : count.toString(),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 6),

              // Title - Very compact
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white70 : Colors.black87,
                  height: 1.1,
                ),
                maxLines: 2,
              ),
              SizedBox(height: 2),

              // "Tap to view" - Very small
              Text(
                'Tap',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 8,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionsSection(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.lightTextPrimary,
              ),
            ),
          ),
          SizedBox(
            height: 80,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                SizedBox(width: 2),
                _buildQuickActionButton(
                  icon: Icons.assignment_ind_rounded,
                  label: 'Assignments',
                  color: AppColors.primaryBlue,
                  isDark: isDark,
                  onTap: () => _openAssignmentsScreen(context), // CHANGED HERE
                ),
                _buildQuickActionButton(
                  icon: Icons.calendar_today_rounded,
                  label: 'Schedule',
                  color: Colors.green,
                  isDark: isDark,
                  onTap: () => _showComingSoon(context, 'Schedule'),
                ),
                _buildQuickActionButton(
                  icon: Icons.folder_open_rounded,
                  label: 'Resources',
                  color: Colors.orange,
                  isDark: isDark,
                  onTap: () => _showComingSoon(context, 'Resources'),
                ),
                _buildQuickActionButton(
                  icon: Icons.sports_soccer_rounded,
                  label: 'Activity',
                  color: Colors.teal,
                  isDark: isDark,
                  onTap: () => _openCreateActivityScreen(context),
                ),
                SizedBox(width: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 72,
      margin: const EdgeInsets.only(right: 8),
      child: Material(
        borderRadius: BorderRadius.circular(10),
        color: isDark ? AppColors.darkSurface : Colors.white,
        elevation: 1,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color:
                    isDark ? Colors.transparent : Colors.grey.withOpacity(0.1),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required BuildContext context,
    required String title,
    String? subtitle,
    Widget? trailing,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightTextPrimary,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                ],
              ),
              if (trailing != null) trailing,
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCourseCard(Map<String, dynamic> course, bool isDark) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color:
                isDark ? Colors.black.withOpacity(0.05) : Colors.grey.shade100,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    course['code'] ?? 'N/A',
                    style: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                Spacer(),
                Text(
                  '${course['credits'] ?? '?'} cr',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
            SizedBox(height: 6),
            Text(
              course['name'] ?? 'No course name',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white : Colors.black87,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnnouncementCard(
      Map<String, dynamic> announcement, bool isDark) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color:
                isDark ? Colors.black.withOpacity(0.05) : Colors.grey.shade100,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    announcement['title'] ?? 'No title',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightTextPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  announcement['time'] ?? 'Now',
                  style: TextStyle(
                    fontSize: 9,
                    color: isDark
                        ? AppColors.darkTextSecondary.withOpacity(0.7)
                        : Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              announcement['message'] ?? 'No message',
              style: TextStyle(
                fontSize: 11,
                height: 1.2,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (announcement['author'] != null) ...[
              const SizedBox(height: 4),
              Text(
                'From: ${announcement['author']}',
                style: TextStyle(
                  fontSize: 9,
                  fontStyle: FontStyle.italic,
                  color: isDark
                      ? AppColors.darkTextSecondary.withOpacity(0.7)
                      : Colors.grey.shade600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> activity, bool isDark) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color:
                isDark ? Colors.black.withOpacity(0.05) : Colors.grey.shade100,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getActivityColor(activity['activity_type'])
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    (activity['activity_type'] ?? 'act')
                        .substring(0, 1)
                        .toUpperCase(),
                    style: TextStyle(
                      color: _getActivityColor(activity['activity_type']),
                      fontWeight: FontWeight.bold,
                      fontSize: 9,
                    ),
                  ),
                ),
                Spacer(),
                Icon(Icons.schedule, size: 10, color: Colors.grey),
                SizedBox(width: 2),
                Text(
                  '${activity['start_time']}',
                  style: TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
            SizedBox(height: 4),
            Text(
              activity['title'] ?? 'No title',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 2),
            Text(
              activity['description'] ?? 'No description',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.place, size: 10, color: Colors.grey),
                SizedBox(width: 2),
                Expanded(
                  child: Text(
                    activity['venue'] ?? 'No venue',
                    style: TextStyle(fontSize: 10, color: Colors.grey),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  _capitalize(activity['day_of_week']?.substring(0, 3) ?? ''),
                  style: TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getActivityColor(String activityType) {
    switch (activityType) {
      case 'sports':
        return Colors.green;
      case 'club':
        return Colors.blue;
      case 'event':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _capitalize(String text) {
    if (text.isEmpty) return '';
    return text[0].toUpperCase() + text.substring(1);
  }

  // NEW: Open Assignments Screen
  void _openAssignmentsScreen(BuildContext context) {
    if (_teacherId == null || _teacherId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Teacher ID not available'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssignmentListScreen(teacherId: _teacherId!),
      ),
    );
  }

  // Navigation methods
  void _openNotificationsScreen(BuildContext context) {
    if (_teacherId == null || _teacherId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Teacher ID not available'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            TeacherNotificationsScreen(teacherId: _teacherId!),
      ),
    );
  }

  void _openActivitiesMainScreen(BuildContext context) {
    if (_teacherId == null || _teacherId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Teacher ID not available'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TeacherActivitiesMainScreen(
          teacherId: _teacherId!,
          onActivityChanged: _onActivityChanged,
        ),
      ),
    );
  }

  void _openCoursesScreen(BuildContext context) {
    if (_teacherId == null || _teacherId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Teacher ID not available'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TeacherCoursesScreen(teacherId: _teacherId!),
      ),
    );
  }

  void _openCreateActivityScreen(BuildContext context) {
    if (_teacherId == null || _teacherId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Teacher ID not available'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateActivityScreen(
          teacherId: _teacherId!,
          onActivityCreated: _onActivityChanged,
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Coming Soon'),
        content: Text('$feature feature is coming soon!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _formatDate(DateTime date) {
    final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${weekdays[date.weekday - 1]} ${date.day} ${months[date.month - 1]}';
  }
}