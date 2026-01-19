// lib/student/screens/course_detail_screen.dart
import 'package:catuc/student/services/course_service.dart';
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import 'attendance_screen.dart';
import 'assignmnets_screen.dart';
import 'ca_marks_screen.dart';
import 'materials_screeen.dart';

class CourseDetailScreen extends StatefulWidget {
  final int courseId;
  final String courseName;
  final String courseCode;
  final String instructor;
  final int credits;
  final String level;
  final int semester;
  final String hours;

  const CourseDetailScreen({
    super.key,
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.instructor,
    required this.credits,
    required this.level,
    required this.semester,
    required this.hours,
  });

  @override
  _CourseDetailScreenState createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  final CourseService _courseService = CourseService();
  late Future<Map<String, dynamic>> _courseDetailFuture;
  Map<String, dynamic>? _courseDetails;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _courseDetailFuture = _loadCourseDetails();
  }

  Future<Map<String, dynamic>> _loadCourseDetails() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _courseService.getCourseDetail(widget.courseId);

      setState(() {
        _isLoading = false;
        if (data['success'] == true) {
          _courseDetails = data['course'];
        } else {
          _error = data['error'] ?? 'Failed to load course details';
        }
      });

      return data;
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
      return {'success': false, 'error': e.toString()};
    }
  }

  void _refreshDetails() {
    setState(() {
      _courseDetailFuture = _loadCourseDetails();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _courseDetailFuture,
        builder: (context, snapshot) {
          // Loading state
          if (_isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          // Error state
          if (_error != null ||
              (snapshot.hasData && snapshot.data!['success'] == false)) {
            final error = _error ?? snapshot.data?['error'] ?? 'Unknown error';

            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 60,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Failed to load course details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      error,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _refreshDetails,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          // Success state - build with actual data
          return CustomScrollView(
            slivers: [
              // App Bar with fixed height for small screens
              SliverAppBar(
                expandedHeight: isSmallScreen ? 80 : 90,
                pinned: true,
                backgroundColor: AppColors.primaryBlue,
                iconTheme: const IconThemeData(color: Colors.white),
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: EdgeInsets.symmetric(
                    horizontal: isSmallScreen ? 12 : 16,
                    vertical: isSmallScreen ? 12 : 16,
                  ),
                  centerTitle: false,
                  title: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Course Name (Left)
                      Expanded(
                        child: Text(
                          widget.courseName,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isSmallScreen ? 14 : 16,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Course Code (Right)
                      Text(
                        widget.courseCode,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: isSmallScreen ? 11 : 12,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          AppColors.primaryBlue,
                          AppColors.primaryBlue.withOpacity(0.8),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Course Content
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Course Info Card with fixed max size
                      Container(
                        constraints: const BoxConstraints(
                          maxWidth: 500, // Fixed max width for large screens
                        ),
                        width: double.infinity,
                        padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  Colors.black.withOpacity(isDark ? 0.3 : 0.06),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Course Information',
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.lightTextPrimary,
                                fontSize: isSmallScreen ? 16 : 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Instructor
                            _InfoRow(
                              icon: Icons.person_outline_rounded,
                              label: 'Instructor',
                              value: widget.instructor,
                              isSmallScreen: isSmallScreen,
                            ),
                            const SizedBox(height: 12),

                            // Hours
                            _InfoRow(
                              icon: Icons.schedule_outlined,
                              label: 'Hours',
                              value: widget.hours,
                              isSmallScreen: isSmallScreen,
                            ),
                            const SizedBox(height: 12),

                            // Level
                            _InfoRow(
                              icon: Icons.school_outlined,
                              label: 'Level',
                              value: 'Level ${widget.level}',
                              isSmallScreen: isSmallScreen,
                            ),
                            const SizedBox(height: 12),

                            // Credits
                            _InfoRow(
                              icon: Icons.credit_card_rounded,
                              label: 'Credits',
                              value: '${widget.credits} Credits',
                              isSmallScreen: isSmallScreen,
                            ),
                            const SizedBox(height: 12),

                            // Semester
                            _InfoRow(
                              icon: Icons.calendar_today_rounded,
                              label: 'Semester',
                              value: 'Semester ${widget.semester}',
                              isSmallScreen: isSmallScreen,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Quick Actions Grid
                      Text(
                        'Quick Actions',
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                          fontSize: isSmallScreen ? 16 : 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Grid layout with responsive sizing
                      LayoutBuilder(
                        builder: (context, constraints) {
                          // Calculate responsive grid based on screen width
                          final availableWidth = constraints.maxWidth;
                          final crossAxisCount = availableWidth < 600 ? 2 : 3;
                          final childAspectRatio = isSmallScreen
                              ? 0.8
                              : (availableWidth < 600 ? 0.9 : 1.0);

                          return GridView(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: childAspectRatio,
                            ),
                            children: [
                              _ActionCard(
                                icon: Icons.calendar_today_rounded,
                                title: 'Attendance',
                                subtitle: 'Check Your Attendance',
                                color: AppColors.primaryBlue,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => AttendanceScreen(
                                      courseId: widget.courseId,
                                      courseName: widget.courseName,
                                      courseCode: widget.courseCode,
                                    ),
                                  ),
                                ),
                                isSmallScreen: isSmallScreen,
                              ),
                              _ActionCard(
                                icon: Icons.assignment_outlined,
                                title: 'Assignments',
                                subtitle: 'View Assignments',
                                color: AppColors.primaryBlue,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => AssignmentsScreen(
                                      courseId: widget.courseId,
                                      courseName: widget.courseName,
                                      courseCode: widget.courseCode,
                                    ),
                                  ),
                                ),
                                isSmallScreen: isSmallScreen,
                              ),
                              _ActionCard(
                                icon: Icons.bar_chart_rounded,
                                title: 'CA Marks',
                                subtitle: 'Your Marks',
                                color: AppColors.primaryBlue,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => CAMarksScreen(
                                      courseName: widget.courseName,
                                      courseCode: widget.courseCode,
                                      courseId: widget.courseId,
                                    ),
                                  ),
                                ),
                                isSmallScreen: isSmallScreen,
                              ),
                              _ActionCard(
                                icon: Icons.chat_bubble_outline_rounded,
                                title: 'Chat',
                                subtitle: 'Course Chat',
                                color: AppColors.primaryBlue,
                                onTap: () => _showComingSoon(context, 'Chat'),
                                isSmallScreen: isSmallScreen,
                              ),
                              _ActionCard(
                                icon: Icons.description_outlined,
                                title: 'Materials',
                                subtitle: 'Documents & Videos',
                                color: AppColors.primaryBlue,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => MaterialsScreen(
                                      courseName: widget.courseName,
                                      courseCode: widget.courseCode,
                                      courseId: widget.courseId, 
                                    ),
                                  ),
                                ),
                                isSmallScreen: isSmallScreen,
                              ),
                              _ActionCard(
                                icon: Icons.video_library_outlined,
                                title: 'Lectures',
                                subtitle: 'Recorded Lectures',
                                color: AppColors.primaryBlue,
                                onTap: () =>
                                    _showComingSoon(context, 'Lectures'),
                                isSmallScreen: isSmallScreen,
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 24),

                      // Additional Information Card (if available)
                      if (_courseDetails != null) ...[
                        Container(
                          constraints: const BoxConstraints(
                            maxWidth: 500,
                          ),
                          width: double.infinity,
                          padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkSurface
                                : AppColors.lightSurface,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black
                                    .withOpacity(isDark ? 0.3 : 0.06),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Additional Information',
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.lightTextPrimary,
                                  fontSize: isSmallScreen ? 16 : 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Department
                              if (_courseDetails!['department'] != null)
                                _InfoRow(
                                  icon: Icons.business_outlined,
                                  label: 'Department',
                                  value: _courseDetails!['department']['name'],
                                  isSmallScreen: isSmallScreen,
                                ),

                              // Faculty
                              if (_courseDetails!['faculty'] != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: _InfoRow(
                                    icon: Icons.account_balance_outlined,
                                    label: 'Faculty',
                                    value: _courseDetails!['faculty']['name'],
                                    isSmallScreen: isSmallScreen,
                                  ),
                                ),

                              // Teacher Contact (if available)
                              if (_courseDetails!['teacher'] != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: _InfoRow(
                                    icon: Icons.email_outlined,
                                    label: 'Teacher Email',
                                    value: _courseDetails!['teacher']
                                            ['email'] ??
                                        'Not available',
                                    isSmallScreen: isSmallScreen,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],

                      // Course Description Section
                      Container(
                        constraints: const BoxConstraints(
                          maxWidth: 500,
                        ),
                        width: double.infinity,
                        padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'About This Course',
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.lightTextPrimary,
                                fontSize: isSmallScreen ? 16 : 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'This course covers fundamental concepts and practical applications. '
                              'Check the materials section for resources and the assignments section '
                              'for ongoing work.',
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                                fontSize: isSmallScreen ? 13 : 14,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature feature coming soon!'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isSmallScreen;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.isSmallScreen,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Row(
      children: [
        Icon(
          icon,
          size: isSmallScreen ? 18 : 20,
          color: secondaryColor,
        ),
        SizedBox(width: isSmallScreen ? 8 : 12),
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: TextStyle(
              color: secondaryColor,
              fontSize: isSmallScreen ? 13 : 14,
            ),
          ),
        ),
        const Spacer(flex: 1),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.lightTextPrimary,
              fontSize: isSmallScreen ? 13 : 14,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  final bool isSmallScreen;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
    required this.isSmallScreen,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.1), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.3 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon Container
            Container(
              padding: EdgeInsets.all(isSmallScreen ? 6 : 8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: color,
                size: isSmallScreen ? 18 : 22,
              ),
            ),
            SizedBox(height: isSmallScreen ? 8 : 12),

            // Title
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.lightTextPrimary,
                fontSize: isSmallScreen ? 13 : 14,
                fontWeight: FontWeight.w600,
              ),
            ),

            // Subtitle
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
                fontSize: isSmallScreen ? 11 : 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
