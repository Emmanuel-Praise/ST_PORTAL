// lib/teacher/screens/course/assignments/assignment_list_screen.dart
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/teacher/serivices/assignment_service.dart';
import 'package:catuc/teacher/serivices/api_service.dart';
import 'package:catuc/services/auth_service.dart';
import '../models/assignment.dart';
import 'assignment_create_screen.dart';
import 'assignment_detail_screen.dart';
import 'submissions_screen.dart';

class AssignmentListScreen extends StatefulWidget {
  final int courseId;
  final String courseCode;

  const AssignmentListScreen({
    super.key,
    required this.courseId,
    required this.courseCode,
  });

  @override
  State<AssignmentListScreen> createState() => _AssignmentListScreenState();
}

class _AssignmentListScreenState extends State<AssignmentListScreen> {
  final AssignmentService _assignmentService = AssignmentService();
  final AuthService _authService = AuthService();
  
  List<Assignment> _assignments = [];
  List<Assignment> _filteredAssignments = [];
  bool _isLoading = true;
  String _error = '';
  String? _teacherId;
  
  // Filters
  String _currentFilter = 'all'; // 'all', 'active', 'overdue', 'draft', 'published'
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadAssignments();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAssignments() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      // Get teacher ID
      _teacherId = await _authService.getMatricForMessaging();
      
      if (_teacherId == null || _teacherId!.isEmpty) {
        setState(() {
          _error = 'Teacher ID not found';
          _isLoading = false;
        });
        return;
      }

      // Fetch assignments from API
      final response = await _assignmentService.getCourseAssignments(
        widget.courseId,
        teacherId: _teacherId,
        status: _currentFilter == 'all' ? null : _currentFilter,
      );
      
      if (response['success'] == true) {
        final data = response['data'];
        final assignmentsData = data['assignments'] as List<dynamic>;
        
        setState(() {
          _assignments = assignmentsData.map((json) => Assignment.fromJson(json)).toList();
          _filteredAssignments = List.from(_assignments);
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['error'] ?? 'Failed to load assignments';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error loading assignments: $e';
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredAssignments = List.from(_assignments);
      } else {
        _filteredAssignments = _assignments.where((assignment) {
          return assignment.title.toLowerCase().contains(query) ||
                 assignment.description.toLowerCase().contains(query) ||
                 assignment.courseCode.toLowerCase().contains(query);
        }).toList();
      }
    });
  }

  void _applyFilter(String filter) {
    setState(() {
      _currentFilter = filter;
    });
    _loadAssignments();
  }

  Future<void> _deleteAssignment(Assignment assignment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Assignment'),
        content: Text('Are you sure you want to delete "${assignment.title}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && _teacherId != null) {
      try {
        setState(() {
          _isLoading = true;
        });

        final response = await _assignmentService.deleteAssignment(assignment.id, _teacherId!);
        
        if (response['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Assignment "${assignment.title}" deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
          _loadAssignments();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete assignment: ${response['error']}'),
              backgroundColor: Colors.red,
            ),
          );
          setState(() {
            _isLoading = false;
          });
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting assignment: $e'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Assignments - ${widget.courseCode}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAssignments,
          ),
        ],
      ),
      body: _isLoading
          ? _buildLoading()
          : _error.isNotEmpty
              ? _buildError()
              : _buildContent(),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AssignmentCreateScreen(
                courseId: widget.courseId,
                courseCode: widget.courseCode,
              ),
            ),
          ).then((_) => _loadAssignments());
        },
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading assignments...'),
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
            onPressed: _loadAssignments,
            child: Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search assignments...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Theme.of(context).cardColor,
            ),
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
              _buildFilterChip('Active', 'active'),
              _buildFilterChip('Overdue', 'overdue'),
              _buildFilterChip('Published', 'published'),
              _buildFilterChip('Drafts', 'draft'),
            ],
          ),
        ),

        // Stats
        if (_assignments.isNotEmpty) _buildStats(),

        // Assignment list
        Expanded(
          child: _filteredAssignments.isEmpty
              ? _buildEmpty()
              : RefreshIndicator(
                  onRefresh: _loadAssignments,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredAssignments.length,
                    itemBuilder: (context, index) {
                      final assignment = _filteredAssignments[index];
                      return _buildAssignmentCard(assignment);
                    },
                  ),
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

  Widget _buildStats() {
    final total = _assignments.length;
    final overdue = _assignments.where((a) => a.isOverdue).length;
    final active = _assignments.where((a) => !a.isOverdue).length;
    final published = _assignments.where((a) => a.isPublished).length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          _buildStatCard('Total', total.toString(), Colors.blue),
          _buildStatCard('Active', active.toString(), Colors.green),
          _buildStatCard('Overdue', overdue.toString(), Colors.red),
          _buildStatCard('Published', published.toString(), Colors.purple),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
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
          Icon(
            Icons.assignment_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Assignments Found',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).textTheme.titleMedium?.color,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            _currentFilter != 'all'
                ? 'No ${_currentFilter} assignments'
                : 'Tap + to create your first assignment',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssignmentCard(Assignment assignment) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 12),
      color: Theme.of(context).cardColor,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AssignmentDetailScreen(
                assignmentId: assignment.id,
                courseCode: assignment.courseCode,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      assignment.title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.color,
                          ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert),
                    onSelected: (value) {
                      if (value == 'view') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AssignmentDetailScreen(
                              assignmentId: assignment.id,
                              courseCode: assignment.courseCode,
                            ),
                          ),
                        );
                      } else if (value == 'submissions') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SubmissionsScreen(
                              assignmentId: assignment.id,
                              assignmentTitle: assignment.title,
                              courseCode: assignment.courseCode,
                            ),
                          ),
                        );
                      } else if (value == 'edit') {
                        // Implement edit screen
                      } else if (value == 'delete') {
                        _deleteAssignment(assignment);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'view',
                        child: Row(
                          children: [
                            Icon(Icons.visibility_outlined, size: 20),
                            SizedBox(width: 8),
                            Text('View Details'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'submissions',
                        child: Row(
                          children: [
                            Icon(Icons.assignment_turned_in_outlined, size: 20),
                            SizedBox(width: 8),
                            Text('View Submissions'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 20),
                            SizedBox(width: 8),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outlined, size: 20, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Delete', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              
              const SizedBox(height: 8),
              
              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: assignment.isOverdue
                      ? Colors.red.withOpacity(0.1)
                      : assignment.daysLeft <= 3
                          ? Colors.orange.withOpacity(0.1)
                          : Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      assignment.isOverdue ? Icons.warning_amber : Icons.access_time,
                      size: 12,
                      color: assignment.isOverdue
                          ? Colors.red
                          : assignment.daysLeft <= 3
                              ? Colors.orange
                              : Colors.green,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      assignment.isOverdue 
                          ? 'Overdue' 
                          : assignment.daysLeft == 0
                              ? 'Due Today'
                              : '${assignment.daysLeft} days left',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: assignment.isOverdue
                            ? Colors.red
                            : assignment.daysLeft <= 3
                                ? Colors.orange
                                : Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 12),
              
              Text(
                assignment.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                    ),
              ),
              
              const SizedBox(height: 12),
              
              // Stats row
              Row(
                children: [
                  _buildStatIcon(
                    Icons.people_outline,
                    '${assignment.submissionsCount}/${assignment.submissionsCount + assignment.pendingSubmissionsCount}',
                  ),
                  const SizedBox(width: 12),
                  _buildStatIcon(
                    Icons.grade_outlined,
                    '${assignment.totalPoints} pts',
                  ),
                  const SizedBox(width: 12),
                  _buildStatIcon(
                    Icons.calendar_today_outlined,
                    assignment.dueDateDisplay,
                  ),
                  const Spacer(),
                  if (!assignment.isPublished)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'DRAFT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatIcon(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primaryBlue),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).textTheme.bodySmall?.color,
          ),
        ),
      ],
    );
  }
}