// lib/teacher/screens/assignments/assignment_list_screen.dart - UPDATED
import 'package:catuc/teacher/screens/assignmnets/assignment.dart';
import 'package:catuc/teacher/screens/assignmnets/assignment_service.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
// lib/teacher/screens/assignments/assignment_list_screen.dart - UPDATED

class AssignmentListScreen extends StatefulWidget {
  final String teacherId;

  const AssignmentListScreen({super.key, required this.teacherId});

  @override
  State<AssignmentListScreen> createState() => _AssignmentListScreenState();
}

class _AssignmentListScreenState extends State<AssignmentListScreen> {
  final AssignmentService _assignmentService = AssignmentService();
  List<Assignment> _assignments = [];
  List<Assignment> _filteredAssignments = [];
  Map<String, List<Assignment>> _assignmentsByCourse = {};
  bool _isLoading = true;
  String _error = '';
  String _selectedFilter = 'all'; // all, active, overdue, published
  TextEditingController _searchController = TextEditingController();
  final List<String> _courseFilters = ['All Courses'];
  String _selectedCourseFilter = 'All Courses';

  @override
  void initState() {
    super.initState();
    _loadAssignments();
  }

  Future<void> _loadAssignments() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final result =
          await _assignmentService.getTeacherAssignments(widget.teacherId);

      if (result['success'] == true) {
        final data = result['data'];
        final assignmentsData = data['assignments'] as List<dynamic>;

        setState(() {
          _assignments =
              assignmentsData.map((json) => Assignment.fromJson(json)).toList();
          _filteredAssignments = _assignments;

          // Group assignments by course
          _assignmentsByCourse.clear();
          for (var assignment in _assignments) {
            final courseKey =
                '${assignment.courseCode} - ${assignment.courseName}';
            if (!_assignmentsByCourse.containsKey(courseKey)) {
              _assignmentsByCourse[courseKey] = [];
            }
            _assignmentsByCourse[courseKey]!.add(assignment);
          }

          // Build course filters
          _courseFilters.clear();
          _courseFilters.add('All Courses');
          _courseFilters.addAll(_assignmentsByCourse.keys.toList());

          _isLoading = false;
        });
      } else {
        setState(() {
          _error = result['error'] ?? 'Failed to load assignments';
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

  void _filterAssignments() {
    setState(() {
      // Start with all assignments
      List<Assignment> tempList = List.from(_assignments);

      // Apply status filter
      if (_selectedFilter == 'overdue') {
        tempList = tempList.where((a) => a.isOverdue).toList();
      } else if (_selectedFilter == 'active') {
        tempList = tempList.where((a) => !a.isOverdue).toList();
      } else if (_selectedFilter == 'published') {
        tempList = tempList.where((a) => a.isPublished).toList();
      }

      // Apply course filter
      if (_selectedCourseFilter != 'All Courses') {
        tempList = tempList.where((a) {
          final courseKey = '${a.courseCode} - ${a.courseName}';
          return courseKey == _selectedCourseFilter;
        }).toList();
      }

      // Apply search filter
      if (_searchController.text.isNotEmpty) {
        final searchTerm = _searchController.text.toLowerCase();
        tempList = tempList.where((assignment) {
          return assignment.title.toLowerCase().contains(searchTerm) ||
              assignment.courseCode.toLowerCase().contains(searchTerm) ||
              assignment.courseName.toLowerCase().contains(searchTerm) ||
              assignment.description.toLowerCase().contains(searchTerm);
        }).toList();
      }

      _filteredAssignments = tempList;
    });
  }

  Widget _buildLoading() {
    return const Center(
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Assignments'),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 60, color: Colors.red),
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
              onPressed: _loadAssignments,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyScreen() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Assignments',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAssignments,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Container(
        color: isDark ? Colors.black : Colors.white,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.assignment_outlined,
                size: 80,
                color: isDark ? Colors.white54 : Colors.grey.shade400,
              ),
              const SizedBox(height: 20),
              Text(
                'No Assignments Yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  'When you create assignments for your courses, they will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.white60 : Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAssignmentCard(Assignment assignment) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      color: isDark ? AppColors.darkSurface : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Course and Status Row
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    assignment.courseCode,
                    style: const TextStyle(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: assignment.statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    assignment.status,
                    style: TextStyle(
                      color: assignment.statusColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Title
            Text(
              assignment.title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),

            const SizedBox(height: 8),

            // Description
            Text(
              assignment.description.length > 100
                  ? '${assignment.description.substring(0, 100)}...'
                  : assignment.description,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white70 : Colors.grey.shade700,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 16),

            // Due Date and Points
            Row(
              children: [
                _buildInfoChip(
                  icon: Icons.calendar_today,
                  label: _formatDate(assignment.dueDate),
                  color: Colors.blue,
                  isDark: isDark,
                ),
                const SizedBox(width: 8),
                _buildInfoChip(
                  icon: Icons.grade,
                  label: '${assignment.totalPoints} pts',
                  color: Colors.amber,
                  isDark: isDark,
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Submissions
            Row(
              children: [
                _buildInfoChip(
                  icon: Icons.file_upload,
                  label: '${assignment.submissionsCount} submitted',
                  color: Colors.green,
                  isDark: isDark,
                ),
                const SizedBox(width: 8),
                _buildInfoChip(
                  icon: Icons.pending,
                  label: '${assignment.pendingSubmissionsCount} pending',
                  color: Colors.orange,
                  isDark: isDark,
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Bottom Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Created: ${_formatDate(assignment.createdAt)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white60 : Colors.grey.shade600,
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    // _showAssignmentDetails(assignment);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('View Details'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(
      {required IconData icon,
      required String label,
      required Color color,
      required bool isDark}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800 : color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: isDark ? Border.all(color: Colors.grey.shade700) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isDark ? Colors.white : color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateDay = DateTime(date.year, date.month, date.day);

    if (dateDay == today) {
      return 'Today, ${_formatTime(date)}';
    } else if (dateDay == today.add(const Duration(days: 1))) {
      return 'Tomorrow, ${_formatTime(date)}';
    } else if (dateDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, ${_formatTime(date)}';
    } else {
      final monthNames = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ];
      return '${date.day} ${monthNames[date.month - 1]}, ${_formatTime(date)}';
    }
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Filter Assignments',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // Status Filter
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Status',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildFilterChip('All', 'all'),
                  _buildFilterChip('Active', 'active'),
                  _buildFilterChip('Overdue', 'overdue'),
                  _buildFilterChip('Published', 'published'),
                ],
              ),

              const SizedBox(height: 16),

              // Course Filter
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Course',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 200,
                child: ListView.builder(
                  itemCount: _courseFilters.length,
                  itemBuilder: (context, index) {
                    final course = _courseFilters[index];
                    return RadioListTile<String>(
                      title: Text(course),
                      value: course,
                      groupValue: _selectedCourseFilter,
                      onChanged: (value) {
                        setState(() {
                          _selectedCourseFilter = value!;
                        });
                        Navigator.pop(context);
                        _filterAssignments();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(String label, String value) {
    return FilterChip(
      label: Text(label),
      selected: _selectedFilter == value,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
        });
        _filterAssignments();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return _buildLoading();
    if (_error.isNotEmpty) return _buildError();
    if (_assignments.isEmpty) return _buildEmptyScreen();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Assignments',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
            tooltip: 'Filter assignments',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAssignments,
            tooltip: 'Refresh assignments',
          ),
        ],
      ),
      backgroundColor: isDark ? Colors.black : Colors.white,
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search assignments...',
                hintStyle: TextStyle(
                  color: isDark ? Colors.white60 : Colors.grey.shade600,
                ),
                prefixIcon: Icon(Icons.search,
                    color: isDark ? Colors.white60 : Colors.grey.shade600),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear,
                            color:
                                isDark ? Colors.white60 : Colors.grey.shade600),
                        onPressed: () {
                          _searchController.clear();
                          _filterAssignments();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                      color:
                          isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                      color:
                          isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.primaryBlue),
                ),
                filled: true,
                fillColor: isDark ? Colors.grey.shade900 : Colors.grey.shade50,
              ),
              style: TextStyle(color: isDark ? Colors.white : Colors.black),
              onChanged: (value) {
                _filterAssignments();
              },
            ),
          ),

          // Filter Indicators
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_filteredAssignments.length} assignments',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white60 : Colors.grey.shade600,
                    ),
                  ),
                ),
                const Spacer(),
                if (_selectedFilter != 'all')
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _selectedFilter.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                if (_selectedCourseFilter != 'All Courses')
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _selectedCourseFilter.length > 15
                          ? '${_selectedCourseFilter.substring(0, 15)}...'
                          : _selectedCourseFilter,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.green,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Assignments List
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadAssignments,
              child: _filteredAssignments.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 60,
                            color:
                                isDark ? Colors.white54 : Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No assignments found',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color:
                                  isDark ? Colors.white : Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Try adjusting your filters or search',
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white60
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _filteredAssignments.length,
                      itemBuilder: (context, index) {
                        return _buildAssignmentCard(
                            _filteredAssignments[index]);
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
