import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/teacher/serivices/api_service.dart';

class TeacherCoursesScreen extends StatefulWidget {
  final String teacherId;
  
  const TeacherCoursesScreen({super.key, required this.teacherId});

  @override
  State<TeacherCoursesScreen> createState() => _TeacherCoursesScreenState();
}

class _TeacherCoursesScreenState extends State<TeacherCoursesScreen> {
  late ApiService _apiService;
  List<dynamic> _courses = [];
  bool _isLoading = true;
  String _error = '';
  int _total = 0;
  String _selectedLevel = 'all';

  @override
  void initState() {
    super.initState();
    _apiService = ApiService();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final response = await _apiService.getTeacherAllCourses(widget.teacherId);
      
      if (response['success'] == true) {
        setState(() {
          _courses = response['data']['courses'] ?? [];
          _total = response['data']['counts']['total'] ?? 0;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['error'] ?? 'Failed to load courses';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Connection error: $e';
        _isLoading = false;
      });
    }
  }

  List<dynamic> get _filteredCourses {
    if (_selectedLevel == 'all') return _courses;
    return _courses.where((course) => course['level'] == _selectedLevel).toList();
  }

  Map<String, int> get _levelCounts {
    Map<String, int> counts = {};
    for (var course in _courses) {
      String level = course['level'] ?? 'unknown';
      counts[level] = (counts[level] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('My Courses'),
        actions: [
          if (_total > 0)
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '$_total',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _error.isNotEmpty
              ? Center(child: Text(_error))
              : _buildContent(isDark),
    );
  }

  Widget _buildContent(bool isDark) {
    return Column(
      children: [
        // Level filter chips
        Container(
          padding: EdgeInsets.symmetric(vertical: 8),
          color: isDark ? AppColors.darkSurface : Colors.grey.shade50,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildLevelChip('all', 'All Courses', _total),
                SizedBox(width: 8),
                _buildLevelChip('100', 'Level 100', _levelCounts['100'] ?? 0),
                SizedBox(width: 8),
                _buildLevelChip('200', 'Level 200', _levelCounts['200'] ?? 0),
                SizedBox(width: 8),
                _buildLevelChip('300', 'Level 300', _levelCounts['300'] ?? 0),
                SizedBox(width: 8),
                _buildLevelChip('400', 'Level 400', _levelCounts['400'] ?? 0),
                SizedBox(width: 8),
                _buildLevelChip('500', 'Level 500', _levelCounts['500'] ?? 0),
              ],
            ),
          ),
        ),
        
        // Courses list
        Expanded(
          child: _courses.isEmpty
              ? _buildEmptyState()
              : _filteredCourses.isEmpty
                  ? _buildNoResults()
                  : _buildCoursesList(isDark),
        ),
      ],
    );
  }

  Widget _buildLevelChip(String value, String label, int count) {
    final isSelected = _selectedLevel == value;
    
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (count > 0) ...[
            SizedBox(width: 4),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                count.toString(),
                style: TextStyle(
                  fontSize: 10,
                  color: isSelected ? AppColors.primaryBlue : Colors.grey.shade700,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedLevel = value;
        });
      },
      backgroundColor: Colors.grey.shade200,
      selectedColor: AppColors.primaryBlue,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.school_outlined, size: 80, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'No courses assigned',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          SizedBox(height: 8),
          Text(
            'Contact your dean for course assignments',
            style: TextStyle(fontSize: 14, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildNoResults() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 60, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'No Level $_selectedLevel courses found',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
          SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() { _selectedLevel = 'all'; }),
            child: Text('Show all courses'),
          ),
        ],
      ),
    );
  }

  Widget _buildCoursesList(bool isDark) {
    return RefreshIndicator(
      onRefresh: _loadCourses,
      child: ListView.builder(
        itemCount: _filteredCourses.length,
        itemBuilder: (context, index) {
          final course = _filteredCourses[index];
          return _buildCourseCard(course, isDark);
        },
      ),
    );
  }

  Widget _buildCourseCard(Map<String, dynamic> course, bool isDark) {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: isDark ? AppColors.darkSurface : Colors.white,
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getLevelColor(course['level']).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Level ${course['level']}',
                          style: TextStyle(
                            color: _getLevelColor(course['level']),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        course['code'] ?? 'N/A',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${course['credits'] ?? '0'}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                          Text(
                            'Credits',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 12),
            Text(
              course['name'] ?? 'No course name',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Chip(
                  label: Text('${course['hours']} hours'),
                  backgroundColor: Colors.green.shade50,
                ),
                SizedBox(width: 8),
                Chip(
                  label: Text(course['department'] ?? 'Department'),
                  backgroundColor: Colors.purple.shade50,
                ),
              ],
            ),
            SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _viewStudents(course),
                    icon: Icon(Icons.people_outline),
                    label: Text('Students (0)'),
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _viewAssignments(course),
                    icon: Icon(Icons.assignment_outlined),
                    label: Text('Assignments (0)'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getLevelColor(String level) {
    switch (level) {
      case '100':
        return Colors.green;
      case '200':
        return Colors.blue;
      case '300':
        return Colors.orange;
      case '400':
        return Colors.purple;
      case '500':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void _viewStudents(Map<String, dynamic> course) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Students - ${course['code']}'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.people_outline, size: 60, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'Student enrollment coming soon',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  void _viewAssignments(Map<String, dynamic> course) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Assignments - ${course['code']}'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.assignment_outlined, size: 60, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'Assignment management coming soon',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }
}