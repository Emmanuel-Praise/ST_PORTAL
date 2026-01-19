import 'package:catuc/student/services/attendance_service.dart' show AttendanceService;
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';


class AttendanceScreen extends StatefulWidget {
  final int courseId;
  final String courseName;
  final String courseCode;

  const AttendanceScreen({
    super.key,
    required this.courseId,
    required this.courseName,
    required this.courseCode,
  });

  @override
  _AttendanceScreenState createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final AttendanceService _attendanceService = AttendanceService();
  late Future<Map<String, dynamic>> _attendanceFuture;
  List<dynamic> _attendanceRecords = [];
  Map<String, dynamic>? _summary;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _attendanceFuture = _loadAttendance();
  }

  Future<Map<String, dynamic>> _loadAttendance() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _attendanceService.getCourseAttendance(widget.courseId);
      
      setState(() {
        _isLoading = false;
        if (data['success'] == true) {
          _attendanceRecords = data['attendance_records'] ?? [];
          _summary = data['attendance_summary'] ?? {};
        } else {
          _error = data['error'] ?? 'Failed to load attendance';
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

  void _refreshAttendance() {
    setState(() {
      _attendanceFuture = _loadAttendance();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: isDark ? Colors.white : AppColors.lightTextPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Attendance',
              style: TextStyle(
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            Text(
              widget.courseCode,
              style: TextStyle(
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.refresh,
              color: isDark ? Colors.white70 : AppColors.lightTextPrimary,
            ),
            onPressed: _refreshAttendance,
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _attendanceFuture,
        builder: (context, snapshot) {
          // Loading state
          if (_isLoading) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Loading attendance...',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                ],
              ),
            );
          }

          // Error state
          if (_error != null) {
            return Center(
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
                    'Failed to load attendance',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _refreshAttendance,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          // Check if no attendance records
          if (_summary == null || _summary!['total_classes'] == 0) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 60,
                    color: isDark ? Colors.white54 : Colors.black38,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'No Attendance Records',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Attendance has not been taken for this course yet',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.white60 : Colors.black45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _refreshAttendance,
                    child: const Text('Refresh'),
                  ),
                ],
              ),
            );
          }

          // Calculate values
          final totalClasses = _summary!['total_classes'] ?? 0;
          final presentCount = _summary!['present_count'] ?? 0;
          final absentCount = _summary!['absent_count'] ?? 0;
          final attendancePercentage = _summary!['attendance_percentage'] ?? 0.0;
          final presentOn10 = _summary!['present_on_10'] ?? 0.0;
          final absentOn10 = _summary!['absent_on_10'] ?? 0.0;

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              // Attendance Summary Card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primaryBlue,
                      AppColors.primaryBlue.withOpacity(0.85),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlue.withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Overall attendance percentage
                    Text(
                      'Overall Attendance',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${attendancePercentage.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      _summary!['status'] ?? '',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Fraction Display: Present / Total
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          // Present/Absent as fraction
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '$presentCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 48,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                '/$totalClasses',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.6),
                                  fontSize: 28,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Classes attended out of $totalClasses total classes',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),

                          // Stats on scale of 10
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _StatItem(
                                label: 'Present',
                                value: presentCount.toString(),
                                valueOn10: presentOn10.toStringAsFixed(1),
                                icon: Icons.check_circle_outline,
                                color: Colors.green,
                              ),
                              Container(width: 1, height: 20, color: Colors.white24),
                              _StatItem(
                                label: 'Absent',
                                value: absentCount.toString(),
                                valueOn10: absentOn10.toStringAsFixed(1),
                                icon: Icons.cancel_outlined,
                                color: Colors.red,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Attendance History Header
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Attendance History',
                        style: TextStyle(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getStatusColor(_summary!['status'] ?? ''),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _summary!['status'] ?? '',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Attendance History List
                  _buildAttendanceHistory(isDark),
                ],
              ),

              // Statistics Section
              const SizedBox(height: 24),
              Text(
                'Detailed Statistics',
                style: TextStyle(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),

              FutureBuilder<Map<String, dynamic>>(
                future: _attendanceService.getAttendanceStats(widget.courseId),
                builder: (context, statsSnapshot) {
                  if (statsSnapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (statsSnapshot.hasError || 
                      !statsSnapshot.hasData || 
                      statsSnapshot.data!['success'] != true) {
                    return Container(); // Hide if error
                  }

                  final stats = statsSnapshot.data!['statistics'];
                  final currentMonth = stats['current_month'];
                  final lastMonth = stats['last_month'];
                  final overall = stats['overall'];

                  return Column(
                    children: [
                      // Monthly Statistics
                      Row(
                        children: [
                          _StatCard(
                            title: 'This Month',
                            present: currentMonth['present'],
                            total: currentMonth['total'],
                            on10: currentMonth['on_10'].toDouble(),
                            isDark: isDark,
                          ),
                          const SizedBox(width: 12),
                          _StatCard(
                            title: 'Last Month',
                            present: lastMonth['present'],
                            total: lastMonth['total'],
                            on10: lastMonth['on_10'].toDouble(),
                            isDark: isDark,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _StatCard(
                        title: 'Overall',
                        present: overall['present'],
                        total: overall['total'],
                        on10: overall['on_10'].toDouble(),
                        isDark: isDark,
                        isLarge: true,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAttendanceHistory(bool isDark) {
    // Filter attendance records (only those with attendance taken)
    List<dynamic> filteredRecords = _attendanceRecords
        .where((record) => record['is_attendance_taken'] == true)
        .toList();

    if (filteredRecords.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[900] : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(
              Icons.info_outline,
              size: 40,
              color: isDark ? Colors.white60 : Colors.black54,
            ),
            const SizedBox(height: 12),
            Text(
              'No attendance has been taken yet',
              style: TextStyle(
                color: isDark ? Colors.white70 : Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Attendance records will appear here once attendance is marked',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white60 : Colors.black54,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: filteredRecords.map((record) => _AttendanceRecordCard(
        record: record,
        isDark: isDark,
      )).toList(),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'excellent':
        return Colors.green;
      case 'good':
        return Colors.blue;
      case 'fair':
        return Colors.orange;
      case 'poor':
        return Colors.red;
      default:
        return AppColors.primaryBlue;
    }
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final String valueOn10;
  final IconData icon;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.valueOn10,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            '$valueOn10/10',
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _AttendanceRecordCard extends StatelessWidget {
  final Map<String, dynamic> record;
  final bool isDark;

  const _AttendanceRecordCard({
    required this.record,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final date = DateTime.parse(record['date']);
    final isPresent = record['status'] == 'present';
    final statusColor = isPresent ? Colors.green : Colors.red;
    final statusText = isPresent ? 'PRESENT' : 'ABSENT';
    final icon = isPresent ? Icons.check_rounded : Icons.close_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Status Icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: statusColor, size: 22),
          ),
          const SizedBox(width: 16),

          // Date and Day Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(date),
                  style: TextStyle(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _getDayOfWeek(date),
                  style: TextStyle(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                // Class statistics
                Text(
                  '${record['present_count']} present • ${record['absent_count']} absent',
                  style: TextStyle(
                    color: isDark ? Colors.white60 : Colors.black54,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          // Status Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              statusText,
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _getDayOfWeek(DateTime date) {
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 
                  'Friday', 'Saturday', 'Sunday'];
    return days[date.weekday - 1];
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final int present;
  final int total;
  final double on10;
  final bool isDark;
  final bool isLarge;

  const _StatCard({
    required this.title,
    required this.present,
    required this.total,
    required this.on10,
    required this.isDark,
    this.isLarge = false,
  });

  @override
  Widget build(BuildContext context) {
    final double percentage = total > 0 ? (present / total * 100) : 0;
    final backgroundColor = isDark ? Colors.grey[900] : Colors.grey[100];

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: isDark ? Colors.white70 : Colors.black87,
                fontSize: isLarge ? 16 : 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$present/$total',
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                        fontSize: isLarge ? 20 : 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Classes',
                      style: TextStyle(
                        color: isDark ? Colors.white60 : Colors.black54,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${percentage.toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: _getPercentageColor(percentage),
                        fontSize: isLarge ? 18 : 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _getPercentageColor(percentage).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '$on10/10',
                        style: TextStyle(
                          color: _getPercentageColor(percentage),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getPercentageColor(double percentage) {
    if (percentage >= 75) return Colors.green;
    if (percentage >= 50) return Colors.blue;
    if (percentage >= 30) return Colors.orange;
    return Colors.red;
  }
}