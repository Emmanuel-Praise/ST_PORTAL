// lib/student/screens/assignments_screen.dart
import 'package:catuc/student/services/assignment_service.dart';
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';


class AssignmentsScreen extends StatefulWidget {
  final int courseId;
  final String courseName;
  final String courseCode;

  const AssignmentsScreen({
    super.key,
    required this.courseId,
    required this.courseName,
    required this.courseCode,
  });

  @override
  _AssignmentsScreenState createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends State<AssignmentsScreen> {
  final AssignmentService _assignmentService = AssignmentService();
  late Future<Map<String, dynamic>> _assignmentsFuture;
  List<dynamic> _allAssignments = [];
  Map<String, dynamic>? _counts;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _assignmentsFuture = _loadAssignments();
  }

  Future<Map<String, dynamic>> _loadAssignments() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _assignmentService.getCourseAssignments(widget.courseId);
      
      setState(() {
        _isLoading = false;
        if (data['success'] == true) {
          _allAssignments = data['assignments'] ?? [];
          _counts = data['counts'] ?? {};
        } else {
          _error = data['error'] ?? 'Failed to load assignments';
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

  void _refreshAssignments() {
    setState(() {
      _assignmentsFuture = _loadAssignments();
    });
  }

  void _submitAssignment(int assignmentId) {
    // TODO: Implement assignment submission UI
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Submit Assignment'),
        content: const Text('Assignment submission feature will be implemented soon.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Filter assignments by status
    final pendingAssignments = _allAssignments.where((a) => a['status'] == 'pending').toList();
    final overdueAssignments = _allAssignments.where((a) => a['status'] == 'overdue').toList();
    final submittedAssignments = _allAssignments.where((a) => a['status'] == 'submitted').toList();
    final gradedAssignments = _allAssignments.where((a) => a['status'] == 'graded').toList();

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(
              top: 50,
              left: 20,
              right: 20,
              bottom: 20,
            ),
            color: AppColors.primaryBlue,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.arrow_back_ios,
                    color: Colors.white,
                    size: 20,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(height: 15),
                Text(
                  widget.courseName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  widget.courseCode,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          // Loading or Error State
          if (_isLoading)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      'Loading assignments...',
                      style: TextStyle(
                        color: isDark ? Colors.white70 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_error != null)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 60,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Failed to load assignments',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _refreshAssignments,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else if (_allAssignments.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      size: 60,
                      color: isDark ? Colors.white54 : Colors.black38,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No Assignments',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white70 : Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'There are no assignments for this course yet',
                      style: TextStyle(
                        color: isDark ? Colors.white60 : Colors.black45,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Stats Summary
                  if (_counts != null)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.blue[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark ? Colors.blueGrey[700]! : Colors.blue[100]!,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _StatItem(
                            count: _counts!['pending'] ?? 0,
                            label: 'Pending',
                            color: Colors.orange,
                          ),
                          _StatItem(
                            count: _counts!['overdue'] ?? 0,
                            label: 'Overdue',
                            color: Colors.red,
                          ),
                          _StatItem(
                            count: _counts!['graded'] ?? 0,
                            label: 'Graded',
                            color: Colors.green,
                          ),
                          _StatItem(
                            count: _counts!['total'] ?? 0,
                            label: 'Total',
                            color: AppColors.primaryBlue,
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 24),

                  // PENDING ASSIGNMENTS
                  if (pendingAssignments.isNotEmpty) ...[
                    Text(
                      "Pending Assignments",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...pendingAssignments.map((assignment) => 
                      _AssignmentCard(
                        assignment: assignment,
                        onTap: () => _submitAssignment(assignment['id']),
                      )
                    ),
                    const SizedBox(height: 24),
                  ],

                  // OVERDUE ASSIGNMENTS
                  if (overdueAssignments.isNotEmpty) ...[
                    Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text(
                          "Overdue Assignments",
                          style: TextStyle(
                            color: Colors.red[400],
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        children: overdueAssignments.map((assignment) => 
                          _AssignmentCard(
                            assignment: assignment,
                            isOverdue: true,
                            onTap: () => _submitAssignment(assignment['id']),
                          )
                        ).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // GRADED ASSIGNMENTS
                  if (gradedAssignments.isNotEmpty) ...[
                    Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        initiallyExpanded: true,
                        title: Text(
                          "Graded Assignments",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                        children: gradedAssignments.map((assignment) => 
                          _AssignmentCard(
                            assignment: assignment,
                            isGraded: true,
                            onTap: () {}, // View grade details
                          )
                        ).toList(),
                      ),
                    ),
                  ],

                  // SUBMITTED BUT NOT GRADED
                  if (submittedAssignments.isNotEmpty) ...[
                    Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text(
                          "Submitted (Awaiting Grade)",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                        children: submittedAssignments.map((assignment) => 
                          _AssignmentCard(
                            assignment: assignment,
                            isSubmitted: true,
                            onTap: () {}, // View submission details
                          )
                        ).toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
      floatingActionButton: _allAssignments.isNotEmpty
          ? FloatingActionButton(
              onPressed: _refreshAssignments,
              backgroundColor: AppColors.primaryBlue,
              child: const Icon(Icons.refresh, color: Colors.white),
            )
          : null,
    );
  }
}

class _StatItem extends StatelessWidget {
  final int count;
  final String label;
  final Color color;

  const _StatItem({
    required this.count,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white60 : Colors.black54,
          ),
        ),
      ],
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  final Map<String, dynamic> assignment;
  final VoidCallback onTap;
  final bool isOverdue;
  final bool isGraded;
  final bool isSubmitted;

  const _AssignmentCard({
    required this.assignment,
    required this.onTap,
    this.isOverdue = false,
    this.isGraded = false,
    this.isSubmitted = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dueDate = DateTime.parse(assignment['due_date']);
    final formattedDate = '${dueDate.day}/${dueDate.month}/${dueDate.year}';
    
    // Get points info
    final totalPoints = assignment['total_points'] ?? 100;
    final submission = assignment['submission'];
    final pointsAwarded = submission != null ? submission['points_awarded'] : null;
    final grade = submission != null ? submission['grade'] : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isOverdue 
            ? Colors.red.withOpacity(0.2) 
            : isGraded 
              ? Colors.green.withOpacity(0.2)
              : Colors.transparent,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      assignment['title'] ?? 'Untitled Assignment',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Total Points: $totalPoints',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white70 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              // Corner Status
              if (isGraded && pointsAwarded != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.green.withOpacity(0.3)),
                  ),
                  child: Text(
                    '$pointsAwarded/$totalPoints',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                )
              else if (isSubmitted)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.orange.withOpacity(0.3)),
                  ),
                  child: const Text(
                    'SUBMITTED',
                    style: TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                )
              else if (!isOverdue)
                GestureDetector(
                  onTap: onTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'SUBMIT',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            assignment['description'] ?? 'No description',
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white70 : Colors.black87,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.access_time_rounded,
                size: 14,
                color: isOverdue ? Colors.red : Colors.grey,
              ),
              const SizedBox(width: 4),
              Text(
                'Due $formattedDate',
                style: TextStyle(
                  fontSize: 12,
                  color: isOverdue ? Colors.red : Colors.grey,
                ),
              ),
              const Spacer(),
              // Days left indicator
              if (!isOverdue && !isGraded && !isSubmitted)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${assignment['days_left'] ?? 0} days left',
                    style: const TextStyle(
                      fontSize: 10,
                      color: Colors.orange,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
          // Show feedback if graded
          if (isGraded && assignment['submission'] != null && assignment['submission']['feedback'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'Feedback:',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    assignment['submission']['feedback'],
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white60 : Colors.black54,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}