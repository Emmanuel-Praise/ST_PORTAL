import 'package:catuc/services/auth_service.dart';
import 'package:catuc/teacher/serivices/attendance_service.dart';
import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';
import '../models/student.dart';
import '../models/attendance.dart';

class MarkAttendanceScreen extends StatefulWidget {
  final int courseId;
  final String courseCode;

  const MarkAttendanceScreen({
    super.key,
    required this.courseId,
    required this.courseCode,
  });

  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen> {
  final AttendanceService _attendanceService = AttendanceService();
  final AuthService _authService = AuthService();

  DateTime _selectedDate = DateTime.now();
  Map<String, List<Map<String, dynamic>>> _studentsByDepartment = {};
  final Map<String, Map<String, bool>> _attendanceMap = {};
  final Map<String, int> _departmentStats = {};

  bool _isLoading = true;
  String _error = '';
  String? _teacherId;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      // Get teacher ID
      _teacherId = await _authService.getMatricForMessaging();

      if (_teacherId == null || _teacherId!.isEmpty) {
        throw Exception('Teacher ID not found');
      }

      // Load students from backend
      final studentsData =
          await _attendanceService.fetchCourseStudents(widget.courseId);

      setState(() {
        _studentsByDepartment = studentsData;
        _initializeAttendance();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error loading students: $e';
        _isLoading = false;
      });
    }
  }

  void _initializeAttendance() {
    _attendanceMap.clear();
    _departmentStats.clear();

    for (var department in _studentsByDepartment.keys) {
      _attendanceMap[department] = {};
      _departmentStats[department] = 0;

      for (var student in _studentsByDepartment[department]!) {
        _attendanceMap[department]![student['id'].toString()] =
            true; // Default: present
        _departmentStats[department] = (_departmentStats[department] ?? 0) + 1;
      }
    }
  }

  void _toggleAttendance(String department, String studentId) {
    setState(() {
      final wasPresent = _attendanceMap[department]![studentId] ?? true;
      _attendanceMap[department]![studentId] = !wasPresent;

      if (wasPresent) {
        _departmentStats[department] = (_departmentStats[department] ?? 0) - 1;
      } else {
        _departmentStats[department] = (_departmentStats[department] ?? 0) + 1;
      }
    });
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _markAllPresent(String department) {
    setState(() {
      for (var student in _studentsByDepartment[department]!) {
        _attendanceMap[department]![student['id'].toString()] = true;
      }
      _departmentStats[department] = _studentsByDepartment[department]!.length;
    });
  }

  void _markAllAbsent(String department) {
    setState(() {
      for (var student in _studentsByDepartment[department]!) {
        _attendanceMap[department]![student['id'].toString()] = false;
      }
      _departmentStats[department] = 0;
    });
  }

  Future<void> _saveAttendance() async {
    if (_teacherId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Teacher ID not found'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Prepare attendance data
    List<Map<String, dynamic>> attendances = [];
    for (var department in _studentsByDepartment.keys) {
      for (var student in _studentsByDepartment[department]!) {
        attendances.add({
          'student_id': student['id'],
          'is_present':
              _attendanceMap[department]![student['id'].toString()] ?? true,
        });
      }
    }

    try {
      final response = await _attendanceService.createAttendance(
        widget.courseId,
        _teacherId!,
        _selectedDate,
        attendances,
      );

      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Attendance saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save attendance: ${response['error']}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving attendance: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading students...'),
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
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _error,
              style: const TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadStudents,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentSection(String department) {
    final students = _studentsByDepartment[department]!;
    final presentCount = _departmentStats[department]!;
    final totalCount = students.length;
    final percentage =
        totalCount > 0 ? (presentCount / totalCount * 100).round() : 0;

    return Card(
      color: Theme.of(context).cardColor,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Department Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        department,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color:
                                  Theme.of(context).textTheme.titleLarge?.color,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$presentCount/$totalCount present ($percentage%)',
                        style: TextStyle(
                          color: percentage >= 75
                              ? Colors.green
                              : percentage >= 50
                                  ? Colors.orange
                                  : Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check_circle_outline),
                      color: AppColors.primaryBlue, // Changed from Colors.green
                      onPressed: () => _markAllPresent(department),
                      tooltip: 'Mark all present',
                    ),
                    IconButton(
                      icon: const Icon(Icons.cancel_outlined),
                      color: AppColors.primaryBlue, // Changed from Colors.red
                      onPressed: () => _markAllAbsent(department),
                      tooltip: 'Mark all absent',
                    ),
                  ],
                ),
              ],
            ),

            const Divider(height: 24),

            // Students List
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: students.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final student = students[index];
                final studentId = student['id'].toString();
                final isPresent =
                    _attendanceMap[department]![studentId] ?? true;

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isPresent
                        ? AppColors.primaryBlue.withOpacity(0.1) // Fixed color
                        : Colors.grey.withOpacity(0.3), // Changed from red
                    child: Icon(
                      isPresent ? Icons.person : Icons.person_outline,
                      color: isPresent
                          ? AppColors.primaryBlue
                          : Colors.grey, // Fixed color
                    ),
                  ),
                  title: Text(
                    student['name'],
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).textTheme.bodyLarge?.color,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    student['matricule'],
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).textTheme.bodyMedium?.color,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    icon: Icon(
                      isPresent ? Icons.check_circle : Icons.cancel,
                      color: isPresent
                          ? AppColors.primaryBlue
                          : Colors.grey, // Fixed color
                      size: 30,
                    ),
                    onPressed: () => _toggleAttendance(department, studentId),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return _buildLoading();
    if (_error.isNotEmpty) return _buildError();

    final totalStudents = _studentsByDepartment.values.fold<int>(
      0,
      (sum, students) => sum + students.length,
    );
    final totalPresent = _departmentStats.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );
    final overallPercentage =
        totalStudents > 0 ? (totalPresent / totalStudents * 100).round() : 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Mark Attendance - ${widget.courseCode}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Summary Card
          Card(
            margin: const EdgeInsets.all(16),
            color: Theme.of(context).cardColor,
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Date Selection
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        color: AppColors.primaryBlue,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Attendance for:',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color:
                                  Theme.of(context).textTheme.bodyLarge?.color,
                            ),
                      ),
                      const SizedBox(width: 12),
                      InkWell(
                        onTap: _selectDate,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.primaryBlue),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Text(
                                '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                                style: TextStyle(
                                  color: AppColors.primaryBlue,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.edit_calendar_outlined,
                                color: AppColors.primaryBlue,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Overall Stats
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildStatCard(
                          context,
                          value: totalPresent.toString(),
                          label: 'Present',
                          color: Colors.green,
                        ),
                        const SizedBox(width: 20),
                        _buildStatCard(
                          context,
                          value: (totalStudents - totalPresent).toString(),
                          label: 'Absent',
                          color: Colors.red,
                        ),
                        const SizedBox(width: 20),
                        _buildStatCard(
                          context,
                          value: '$overallPercentage%',
                          label: 'Attendance',
                          color: overallPercentage >= 75
                              ? Colors.green
                              : overallPercentage >= 50
                                  ? Colors.orange
                                  : Colors.red,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Departments List
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _studentsByDepartment.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.group_off,
                              size: 80, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          const Text(
                            'No Students Enrolled',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'No students are currently enrolled in this course',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      children: _studentsByDepartment.keys
                          .map((dept) => _buildDepartmentSection(dept))
                          .toList(),
                    ),
            ),
          ),

          // Save Button
          Container(
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).cardColor,
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _saveAttendance,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 3,
                ),
                child: const Text(
                  'Save Attendance',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).textTheme.bodySmall?.color,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
