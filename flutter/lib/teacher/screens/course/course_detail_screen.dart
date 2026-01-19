// lib/teacher/screens/extra/course_detail_screen.dart
import 'package:catuc/teacher/screens/course/ca_marks/ca_list_screen.dart';
import 'package:catuc/teacher/screens/course/exam_marks/exam_enter_marks_screen.dart';
import 'package:catuc/teacher/screens/course/assignments/assignment_list_screen.dart';
import 'package:catuc/teacher/screens/course/attendance/mark_attendance_screen.dart';
import 'package:catuc/teacher/screens/course/attendance/view_attendance_screen.dart';
import 'package:catuc/teacher/screens/course/exam_marks/exam_home_screen.dart';
import 'package:catuc/teacher/screens/course/models/course.dart';
import 'package:catuc/teacher/screens/course/resources/resource_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/teacher/serivices/course_service.dart';

class CourseDetailScreen extends StatefulWidget {
  final Course course;

  const CourseDetailScreen({super.key, required this.course});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  final CourseService _courseService = CourseService();
  Map<String, dynamic>? _courseDetails;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Optionally fetch more details if needed
    // _loadCourseDetails();
  }

  Future<void> _loadCourseDetails() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final response = await _courseService.getCourseDetails(widget.course.id);

      if (response['success'] == true) {
        setState(() {
          _courseDetails = response['data']['course'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Responsive grid layout helper
  int _getCrossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (width > 1200) return 4; // Extra large screens
    if (width > 800) return 3; // Tablets and large screens
    if (width > 600) return 2; // Medium screens
    return 2; // Phones
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          constraints: BoxConstraints(
            minHeight: 80, // Fixed minimum height
            maxHeight: 100, // Fixed maximum height to prevent overflow
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    overflow: TextOverflow.ellipsis,
                  ),
                  maxLines: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Navigation to Attendance Selection Page
  void _navigateToAttendanceSelection() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AttendanceSelectionScreen(
          courseId: widget.course.id,
          courseCode: widget.course.code,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    final details = _courseDetails ?? {};

    return Scaffold(
      appBar: AppBar(
        title: Text(
          course.code,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        actions: [
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.all(16), // Reduced padding for small screens
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Course Info Card
              Card(
                elevation: 4,
                color: Theme.of(context).cardColor,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color:
                                  Theme.of(context).textTheme.titleLarge?.color,
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        context,
                        icon: Icons.code_outlined,
                        text: 'Code: ${course.code}',
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(
                        context,
                        icon: Icons.school_outlined,
                        text: 'Department: ${course.department}',
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(
                        context,
                        icon: Icons.account_balance_outlined,
                        text: 'Faculty: ${course.faculty}',
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(
                        context,
                        icon: Icons.format_list_numbered_outlined,
                        text:
                            'Level: ${course.level} • Semester: ${course.semester}',
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(
                        context,
                        icon: Icons.credit_score_outlined,
                        text:
                            'Credits: ${course.credits} • Hours: ${course.hours}/week',
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(
                        context,
                        icon: Icons.people_outline,
                        text: 'Students: ${course.studentCount}',
                      ),
                      if (course.teacher != null) ...[
                        const SizedBox(height: 8),
                        _buildInfoRow(
                          context,
                          icon: Icons.person_outline,
                          text:
                              'Teacher: ${course.teacher!['full_name'] ?? ''}',
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Action Buttons Grid
              Text(
                'Course Management',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: _getCrossAxisCount(context),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.0, // Square aspect ratio for stability
                children: [
                  _buildActionButton(
                    icon: Icons.assignment_outlined,
                    label: 'Assignments',
                    color: Colors.blue,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AssignmentListScreen(
                            courseId: course.id,
                            courseCode: course.code,
                          ),
                        ),
                      );
                    },
                  ),
                  _buildActionButton(
                    icon: Icons.attach_file_outlined,
                    label: 'Resources',
                    color: Colors.green,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ResourcesListScreen(
                            courseId: course.id,
                            courseCode: course.code,
                          ),
                        ),
                      );
                    },
                  ),
                  _buildActionButton(
                    icon: Icons.chat_outlined,
                    label: 'Chat',
                    color: Colors.orange,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Chat feature coming soon!'),
                        ),
                      );
                    },
                  ),
                  _buildActionButton(
                    icon: Icons.check_circle_outline,
                    label: 'Attendance',
                    color: Colors.purple,
                    onTap: _navigateToAttendanceSelection,
                  ),
                  _buildActionButton(
                    icon: Icons.assessment_outlined,
                    label: 'Input CA Marks',
                    color: Colors.teal,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CAListScreen(
                            courseId: course.id,
                            courseCode: course.code,
                          ),
                        ),
                      );
                    },
                  ),
                  _buildActionButton(
                    icon: Icons.grading_outlined,
                    label: 'Exam Marks',
                    color: Colors.red,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ExamHomeScreen(
                            courseId: course.id,
                            courseCode: course.code,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),

              // Add some extra space at the bottom
              SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context, {
    required IconData icon,
    required String text,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primaryBlue),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// New Attendance Selection Screen
class AttendanceSelectionScreen extends StatelessWidget {
  final int courseId;
  final String courseCode;

  const AttendanceSelectionScreen({
    super.key,
    required this.courseId,
    required this.courseCode,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Attendance - $courseCode',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select Attendance Option',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose how you want to manage attendance for this course',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 32),

              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _buildAttendanceOption(
                      context,
                      icon: Icons.add_circle_outlined,
                      title: 'Mark Attendance',
                      subtitle: 'Take attendance for today or a specific date',
                      color: Colors.purple,
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MarkAttendanceScreen(
                              courseId: courseId,
                              courseCode: courseCode,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildAttendanceOption(
                      context,
                      icon: Icons.visibility_outlined,
                      title: 'View Records',
                      subtitle: 'View and manage existing attendance records',
                      color: Colors.blue,
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ViewAttendanceScreen(
                              courseId: courseId,
                              courseCode: courseCode,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Back button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Back to Course',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttendanceOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: Colors.grey,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
