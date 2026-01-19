// lib/teacher/screens/course/assignments/assignment_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/teacher/serivices/assignment_service.dart';
import 'package:catuc/services/auth_service.dart';
import '../models/assignment.dart';
import 'submissions_screen.dart';

class AssignmentDetailScreen extends StatefulWidget {
  final int assignmentId;
  final String courseCode;

  const AssignmentDetailScreen({
    super.key,
    required this.assignmentId,
    required this.courseCode,
  });

  @override
  State<AssignmentDetailScreen> createState() => _AssignmentDetailScreenState();
}

class _AssignmentDetailScreenState extends State<AssignmentDetailScreen> {
  final AssignmentService _assignmentService = AssignmentService();
  final AuthService _authService = AuthService();
  
  Map<String, dynamic>? _assignmentData;
  Map<String, dynamic>? _stats;
  List<dynamic>? _submissions;
  bool _isLoading = true;
  String _error = '';
  String? _teacherId;

  @override
  void initState() {
    super.initState();
    _loadAssignmentDetails();
  }

  Future<void> _loadAssignmentDetails() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      _teacherId = await _authService.getMatricForMessaging();
      
      if (_teacherId == null || _teacherId!.isEmpty) {
        setState(() {
          _error = 'Teacher ID not found';
          _isLoading = false;
        });
        return;
      }

      final response = await _assignmentService.getAssignmentDetail(
        widget.assignmentId,
        teacherId: _teacherId,
      );
      
      if (response['success'] == true) {
        setState(() {
          _assignmentData = response['data']['assignment'];
          _stats = response['data']['stats'];
          _submissions = response['data']['submissions'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['error'] ?? 'Failed to load assignment details';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error loading assignment details: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Assignment - ${widget.courseCode}',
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
      body: _isLoading
          ? _buildLoading()
          : _error.isNotEmpty
              ? _buildError()
              : _buildContent(),
      floatingActionButton: _assignmentData != null && _stats != null
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SubmissionsScreen(
                      assignmentId: widget.assignmentId,
                      assignmentTitle: _assignmentData!['title'],
                      courseCode: widget.courseCode,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.assignment_turned_in_outlined),
              label: const Text('View Submissions'),
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            )
          : null,
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading assignment details...'),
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
              style: TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadAssignmentDetails,
            child: Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final assignment = _assignmentData!;
    final stats = _stats!;
    final isOverdue = assignment['is_overdue'] ?? false;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Text(
                  assignment['title'],
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).textTheme.headlineSmall?.color,
                      ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isOverdue
                      ? Colors.red.withOpacity(0.1)
                      : Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isOverdue ? 'OVERDUE' : 'ACTIVE',
                  style: TextStyle(
                    color: isOverdue ? Colors.red : Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 8),
          
          Text(
            'Course: ${assignment['course_name']} (${assignment['course_code']})',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
                ),
          ),
          
          const SizedBox(height: 30),
          
          // Stats Cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Students',
                  stats['student_count'].toString(),
                  Icons.people_outline,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Submitted',
                  '${stats['submitted_count']}/${stats['student_count']}',
                  Icons.assignment_turned_in_outlined,
                  Colors.green,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 12),
          
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Graded',
                  stats['graded_count'].toString(),
                  Icons.grading_outlined,
                  Colors.purple,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Late',
                  stats['late_count'].toString(),
                  Icons.warning_amber_outlined,
                  Colors.orange,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 30),
          
          // Assignment Details
          Text(
            'Assignment Details',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).textTheme.titleLarge?.color,
                ),
          ),
          
          const SizedBox(height: 16),
          
          Card(
            color: Theme.of(context).cardColor,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Description
                  Text(
                    'Description',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).textTheme.titleMedium?.color,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    assignment['description'],
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).textTheme.bodyMedium?.color,
                        ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Instructions (if available)
                  if (assignment['instructions'] != null) ...[
                    Text(
                      'Instructions',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).textTheme.titleMedium?.color,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      assignment['instructions'],
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).textTheme.bodyMedium?.color,
                          ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  
                  // Points and Dates
                  Row(
                    children: [
                      _buildDetailItem(
                        Icons.grade_outlined,
                        '${assignment['total_points']} points',
                        Colors.blue,
                      ),
                      const Spacer(),
                      _buildDetailItem(
                        Icons.calendar_today_outlined,
                        'Due: ${assignment['due_date_display']}',
                        isOverdue ? Colors.red : Colors.green,
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Status
                  Row(
                    children: [
                      _buildDetailItem(
                        Icons.publish_outlined,
                        assignment['is_published'] ? 'Published' : 'Draft',
                        assignment['is_published'] ? Colors.green : Colors.orange,
                      ),
                      const Spacer(),
                      _buildDetailItem(
                        Icons.person_outline,
                        'By: ${assignment['teacher_name']}',
                        Colors.grey,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 30),
          
          // Recent Submissions (if any)
          if (_submissions != null && _submissions!.isNotEmpty) ...[
            Text(
              'Recent Submissions',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).textTheme.titleLarge?.color,
                  ),
            ),
            
            const SizedBox(height: 16),
            
            ..._submissions!.take(3).map((submission) {
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                color: Theme.of(context).cardColor,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: submission['is_graded'] 
                        ? Colors.green.withOpacity(0.1)
                        : Colors.orange.withOpacity(0.1),
                    foregroundColor: submission['is_graded'] ? Colors.green : Colors.orange,
                    child: Icon(
                      submission['is_graded'] ? Icons.check : Icons.access_time,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    submission['student_name'],
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).textTheme.titleMedium?.color,
                        ),
                  ),
                  subtitle: Text(
                    submission['student_matricule'],
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
                        ),
                  ),
                  trailing: submission['is_graded']
                      ? Text(
                          '${submission['grade'] ?? submission['points_awarded']}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.green,
                          ),
                        )
                      : Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Pending',
                            style: TextStyle(
                              color: Colors.orange,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                ),
              );
            }).toList(),
            
            if (_submissions!.length > 3) ...[
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SubmissionsScreen(
                          assignmentId: widget.assignmentId,
                          assignmentTitle: assignment['title'],
                          courseCode: widget.courseCode,
                        ),
                      ),
                    );
                  },
                  child: const Text('View All Submissions'),
                ),
              ),
            ],
          ],
          
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      color: Theme.of(context).cardColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailItem(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}