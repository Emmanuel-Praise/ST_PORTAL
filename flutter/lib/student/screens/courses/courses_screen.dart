// lib/student/screens/courses_screen.dart
import 'dart:convert';

import 'package:catuc/student/services/course_service.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'course_detail_screen.dart';
import 'package:catuc/services/auth_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  _CoursesScreenState createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  final AuthService _authService = AuthService();
  final CourseService _courseService = CourseService();
  late Future<Map<String, dynamic>> _coursesFuture;
  bool _isRefreshing = false;

// Add this to the initState of CoursesScreen
@override
void initState() {
  super.initState();
  _debugStudentInfo();
  _coursesFuture = _loadCourses();
}

Future<void> _debugStudentInfo() async {
  try {
    final matricule = await _authService.getMatricForMessaging();
    print('🎯 Student matricule: $matricule');
    
    final userData = await _authService.getCompleteCurrentUser();
    print('👤 User data: ${jsonEncode(userData)}');
  } catch (e) {
    print('❌ Debug error: $e');
  }
}

  Future<Map<String, dynamic>> _loadCourses() async {
    try {
      return await _courseService.getStudentCourses();
    } catch (e) {
      // Return empty structure on error
      return {
        'success': false,
        'error': e.toString(),
        'courses': [],
      };
    }
  }

  Future<void> _refreshCourses() async {
    setState(() {
      _isRefreshing = true;
    });

    await _loadCourses();

    setState(() {
      _isRefreshing = false;
      _coursesFuture = _loadCourses();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor:
            isDark ? AppColors.darkSurface : AppColors.lightSurface,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'My Courses',
          style: TextStyle(
            color:
                isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.refresh,
              color: isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.lightTextPrimary,
            ),
            onPressed: _refreshCourses,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshCourses,
        child: FutureBuilder<Map<String, dynamic>>(
          future: _coursesFuture,
          builder: (context, snapshot) {
            // Loading state
            if (snapshot.connectionState == ConnectionState.waiting &&
                !_isRefreshing) {
              return const Center(child: CircularProgressIndicator());
            }

            // Error state
            if (snapshot.hasError ||
                (snapshot.hasData && snapshot.data!['success'] == false)) {
              final error = snapshot.hasError
                  ? snapshot.error.toString()
                  : snapshot.data?['error'] ?? 'Unknown error';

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
                        'Failed to load courses',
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
                        onPressed: _refreshCourses,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                ),
              );
            }

            // Success state
            if (snapshot.hasData && snapshot.data!['success'] == true) {
              final data = snapshot.data!;
              final courses = data['courses'] as List<dynamic>;
              final student = data['student'] as Map<String, dynamic>?;

              if (courses.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.school_outlined,
                        size: 60,
                        color: isDark ? Colors.white54 : Colors.black38,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'No Courses Found',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'You are not enrolled in any courses',
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.white60 : Colors.black45,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: courses.length,
                itemBuilder: (context, index) {
                  final course = courses[index];
                  return CourseCard(
                    course: course,
                    onTap: () => _navigateToCourseDetail(context, course),
                  );
                },
              );
            }

            // Default state
            return const Center(child: Text('No data available'));
          },
        ),
      ),
    );
  }

  void _navigateToCourseDetail(
      BuildContext context, Map<String, dynamic> course) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CourseDetailScreen(
          courseId: course['id'],
          courseName: course['name'],
          courseCode: course['code'],
          instructor: course['instructor'],
          credits: course['credits'],
          level: course['level'],
          semester: course['semester'],
          hours: course['hours'],
        ),
      ),
    );
  }
}

class CourseCard extends StatelessWidget {
  final Map<String, dynamic> course;
  final VoidCallback onTap;

  const CourseCard({
    super.key,
    required this.course,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const primaryColor = AppColors.primaryBlue;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? Colors.white10 : Colors.black12,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Course Icon
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.book_outlined,
                color: primaryColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),

            // Course Information
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Course Code
                  Text(
                    course['code'] ?? 'N/A',
                    style: TextStyle(
                      color: primaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Course Name
                  Text(
                    course['name'] ?? 'Unnamed Course',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),

                  // Instructor
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 14,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          course['instructor'] ?? 'Unknown Instructor',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Course Credits
            Column(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${course['credits'] ?? 0} CR',
                    style: TextStyle(
                      color: primaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  course['level'] ?? 'N/A',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
