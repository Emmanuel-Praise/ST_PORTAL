import 'package:catuc/teacher/serivices/attendance_service.dart';
import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';
import '../models/attendance.dart';

class AttendanceDetailsScreen extends StatefulWidget {
  final int recordId;
  final String courseCode;
  final DateTime date;

  const AttendanceDetailsScreen({
    super.key,
    required this.recordId,
    required this.courseCode,
    required this.date,
  });

  @override
  State<AttendanceDetailsScreen> createState() =>
      _AttendanceDetailsScreenState();
}

class _AttendanceDetailsScreenState extends State<AttendanceDetailsScreen> {
  final AttendanceService _attendanceService = AttendanceService();

  List<DepartmentAttendance> _departments = [];
  bool _isLoading = true;
  String _error = '';
  Map<String, dynamic>? _recordData;

  @override
  void initState() {
    super.initState();
    _loadAttendanceDetails();
  }

  Future<void> _loadAttendanceDetails() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final data =
          await _attendanceService.fetchAttendanceDetails(widget.recordId);

      // Parse department data
      final departmentsData = data['departments'] as List<dynamic>;
      final departments = <DepartmentAttendance>[];

      for (var deptData in departmentsData) {
        final studentsData = deptData['students'] as List<dynamic>;
        final students = studentsData.map((student) {
          return StudentAttendance(
            id: student['id'] ?? 0,
            studentId: student['id'] ?? 0,
            matricule: student['matricule'] ?? '',
            name: student['name'] ?? '',
            department: deptData['department'] ?? '',
            isPresent: student['is_present'] ?? false,
          );
        }).toList();

        departments.add(DepartmentAttendance(
          department: deptData['department'] ?? '',
          students: students,
        ));
      }

      setState(() {
        _departments = departments;
        _recordData = data['attendance_record'];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error loading attendance details: $e';
        _isLoading = false;
      });
    }
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading attendance details...'),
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
            onPressed: _loadAttendanceDetails,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentTable(DepartmentAttendance dept) {
    return Card(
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
                        dept.department,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${dept.presentCount}/${dept.totalCount} present (${dept.percentageFormatted})',
                        style: TextStyle(
                          color: dept.percentage >= 75
                              ? Colors.green
                              : dept.percentage >= 50
                                  ? Colors.orange
                                  : Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Table Header
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      'Matricule',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      'Name',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text(
                      'Status',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryBlue,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),

            // Table Rows
            ...dept.students.map((student) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                decoration: BoxDecoration(
                  border:
                      Border(bottom: BorderSide(color: Colors.grey.shade200)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        student.matricule,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        student.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: student.isPresent
                                ? Colors.green.withOpacity(0.1)
                                : Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            student.isPresent ? 'Present' : 'Absent',
                            style: TextStyle(
                              color:
                                  student.isPresent ? Colors.green : Colors.red,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Attendance Details - ${widget.courseCode}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? _buildLoading()
          : _error.isNotEmpty
              ? _buildError()
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Record Summary
                      if (_recordData != null)
                        Card(
                          color: Theme.of(context).cardColor,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_month_outlined,
                                      color: AppColors.primaryBlue,
                                      size: 24,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'Attendance for ${widget.date.day}/${widget.date.month}/${widget.date.year}',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    _buildStatCard(
                                      'Total',
                                      '${_recordData!['total_students']}',
                                      Colors.blue,
                                    ),
                                    _buildStatCard(
                                      'Present',
                                      '${_recordData!['present_count']}',
                                      Colors.green,
                                    ),
                                    _buildStatCard(
                                      'Absent',
                                      '${_recordData!['absent_count']}',
                                      Colors.red,
                                    ),
                                    _buildStatCard(
                                      'Percentage',
                                      '${(_recordData!['percentage'] ?? 0).toStringAsFixed(1)}%',
                                      (_recordData!['percentage'] ?? 0) >= 75
                                          ? Colors.green
                                          : (_recordData!['percentage'] ?? 0) >=
                                                  50
                                              ? Colors.orange
                                              : Colors.red,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                      const SizedBox(height: 20),

                      // Departments
                      Text(
                        'Attendance by Department',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color:
                                  Theme.of(context).textTheme.titleLarge?.color,
                            ),
                      ),
                      const SizedBox(height: 12),

                      if (_departments.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text(
                              'No attendance data available',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        )
                      else
                        ..._departments.map(_buildDepartmentTable).toList(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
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
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
