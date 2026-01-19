// lib/teacher/screens/course/assignments/submissions_screen.dart
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/teacher/serivices/assignment_service.dart';
import 'package:catuc/services/auth_service.dart';
import '../models/assignment.dart';

class SubmissionsScreen extends StatefulWidget {
  final int assignmentId;
  final String assignmentTitle;
  final String courseCode;

  const SubmissionsScreen({
    super.key,
    required this.assignmentId,
    required this.assignmentTitle,
    required this.courseCode,
  });

  @override
  State<SubmissionsScreen> createState() => _SubmissionsScreenState();
}

class _SubmissionsScreenState extends State<SubmissionsScreen> {
  final AssignmentService _assignmentService = AssignmentService();
  final AuthService _authService = AuthService();
  
  List<dynamic> _submissions = [];
  List<dynamic> _students = [];
  Map<String, dynamic>? _stats;
  bool _isLoading = true;
  String _error = '';
  String? _teacherId;
  
  // Filters
  String _currentFilter = 'all'; // 'all', 'submitted', 'pending', 'graded', 'ungraded', 'late'

  @override
  void initState() {
    super.initState();
    _loadSubmissions();
  }

  Future<void> _loadSubmissions() async {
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

      final response = await _assignmentService.getAssignmentSubmissions(
        widget.assignmentId,
        _teacherId!,
        status: _currentFilter == 'all' ? null : _currentFilter,
      );
      
      if (response['success'] == true) {
        setState(() {
          _submissions = response['data']['submissions'] ?? [];
          _students = response['data']['students'] ?? [];
          _stats = response['data']['stats'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['error'] ?? 'Failed to load submissions';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error loading submissions: $e';
        _isLoading = false;
      });
    }
  }

  void _applyFilter(String filter) {
    setState(() {
      _currentFilter = filter;
    });
    _loadSubmissions();
  }

  Future<void> _gradeSubmission(dynamic submission) async {
    // Show grading dialog
    final gradeController = TextEditingController();
    final feedbackController = TextEditingController();
    
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Grade Submission'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: gradeController,
                  decoration: const InputDecoration(
                    labelText: 'Grade (0-100)',
                    hintText: 'Enter grade',
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: feedbackController,
                  decoration: const InputDecoration(
                    labelText: 'Feedback',
                    hintText: 'Enter feedback for student',
                  ),
                  maxLines: 4,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final grade = gradeController.text.trim();
                if (grade.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a grade'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final gradeValue = double.tryParse(grade);
                if (gradeValue == null || gradeValue < 0 || gradeValue > 100) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a valid grade between 0 and 100'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                try {
                  final response = await _assignmentService.gradeSubmission(
                    submission['id'],
                    _teacherId!,
                    {
                      'grade': gradeValue,
                      'feedback': feedbackController.text.trim(),
                    },
                  );

                  if (response['success'] == true) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Submission graded successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                    _loadSubmissions();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to grade: ${response['error']}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error grading: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Submit Grade'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Submissions - ${widget.courseCode}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSubmissions,
          ),
        ],
      ),
      body: _isLoading
          ? _buildLoading()
          : _error.isNotEmpty
              ? _buildError()
              : _buildContent(),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading submissions...'),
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
            onPressed: _loadSubmissions,
            child: Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final totalStudents = _stats?['total_students'] ?? 0;
    final submitted = _stats?['submitted'] ?? 0;
    final pending = _stats?['pending'] ?? 0;
    final graded = _stats?['graded'] ?? 0;
    final late = _stats?['late'] ?? 0;

    return Column(
      children: [
        // Stats bar
        Container(
          padding: const EdgeInsets.all(16),
          color: Theme.of(context).cardColor,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('Total', totalStudents.toString(), Colors.blue),
              _buildStatItem('Submitted', submitted.toString(), Colors.green),
              _buildStatItem('Pending', pending.toString(), Colors.orange),
              _buildStatItem('Graded', graded.toString(), Colors.purple),
            ],
          ),
        ),

        // Filter chips
        SizedBox(
          height: 50,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _buildFilterChip('All', 'all'),
              _buildFilterChip('Submitted', 'submitted'),
              _buildFilterChip('Pending', 'pending'),
              _buildFilterChip('Graded', 'graded'),
              _buildFilterChip('Ungraded', 'ungraded'),
              _buildFilterChip('Late', 'late'),
            ],
          ),
        ),

        // Submissions list
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadSubmissions,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _currentFilter == 'pending' 
                  ? _students.where((s) => !s['has_submitted']).length
                  : _submissions.length,
              itemBuilder: (context, index) {
                if (_currentFilter == 'pending') {
                  final pendingStudents = _students.where((s) => !s['has_submitted']).toList();
                  final student = pendingStudents[index];
                  return _buildStudentCard(student);
                } else {
                  final submission = _submissions[index];
                  return _buildSubmissionCard(submission);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).textTheme.bodySmall?.color,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: _currentFilter == value,
        onSelected: (_) => _applyFilter(value),
        backgroundColor: Theme.of(context).cardColor,
        selectedColor: AppColors.primaryBlue.withOpacity(0.2),
        labelStyle: TextStyle(
          color: _currentFilter == value 
              ? AppColors.primaryBlue 
              : Theme.of(context).textTheme.bodyMedium?.color,
        ),
        checkmarkColor: AppColors.primaryBlue,
      ),
    );
  }

  Widget _buildStudentCard(Map<String, dynamic> student) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Theme.of(context).cardColor,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.grey.withOpacity(0.2),
          foregroundColor: Colors.grey,
          child: const Icon(Icons.person_outline),
        ),
        title: Text(
          student['name'],
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).textTheme.titleMedium?.color,
              ),
        ),
        subtitle: Text(
          student['matricule'],
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
              ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Not Submitted',
            style: TextStyle(
              color: Colors.orange,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubmissionCard(Map<String, dynamic> submission) {
    final isGraded = submission['is_graded'] ?? false;
    final isLate = submission['is_late'] ?? false;
    final grade = submission['grade'] ?? submission['points_awarded'];
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Theme.of(context).cardColor,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isGraded 
              ? Colors.green.withOpacity(0.1)
              : Colors.orange.withOpacity(0.1),
          foregroundColor: isGraded ? Colors.green : Colors.orange,
          child: Icon(
            isGraded ? Icons.check : Icons.access_time,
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
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              submission['student_matricule'],
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
                  ),
            ),
            if (submission['submitted_at_formatted'] != null)
              Text(
                'Submitted: ${submission['submitted_at_formatted']}',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
          ],
        ),
        trailing: isGraded
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    grade?.toString() ?? '--',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.green,
                    ),
                  ),
                  if (isLate)
                    Text(
                      'Late',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.red,
                      ),
                    ),
                ],
              )
            : ElevatedButton(
                onPressed: () => _gradeSubmission(submission),
                child: const Text('Grade'),
              ),
      ),
    );
  }
}