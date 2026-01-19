
import 'package:catuc/teacher/screens/extra/teacher_activities_screen.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/teacher/serivices/api_service.dart';


class TeacherActivitiesListScreen extends StatefulWidget {
  final String teacherId;
  final VoidCallback? onActivityDeleted;

  const TeacherActivitiesListScreen({
    super.key,
    required this.teacherId,
     this.onActivityDeleted, 
  });

  @override
  State<TeacherActivitiesListScreen> createState() => _TeacherActivitiesListScreenState();
}

class _TeacherActivitiesListScreenState extends State<TeacherActivitiesListScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _activities = [];
  bool _isLoading = true;
  String _error = '';
  String _searchQuery = '';
  String? _selectedType;
  String? _selectedDay;

  final List<Map<String, dynamic>> _activityTypes = [
    {'value': 'sports', 'label': 'Sports'},
    {'value': 'club', 'label': 'Club'},
    {'value': 'event', 'label': 'Event'},
  ];

  final List<Map<String, dynamic>> _days = [
    {'value': 'monday', 'label': 'Monday'},
    {'value': 'tuesday', 'label': 'Tuesday'},
    {'value': 'wednesday', 'label': 'Wednesday'},
    {'value': 'thursday', 'label': 'Thursday'},
    {'value': 'friday', 'label': 'Friday'},
    {'value': 'saturday', 'label': 'Saturday'},
  ];

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final response = await _apiService.getTeacherActivities(widget.teacherId);
      
      if (response['success'] == true) {
        setState(() {
          _activities = response['data']['activities'] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['error'] ?? 'Failed to load activities';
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

Future<void> _deleteActivity(int activityId, String activityTitle) async {
    // Show confirmation dialog
    bool confirmDelete = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Activity'),
        content: Text('Are you sure you want to delete "$activityTitle"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    ) ?? false;

    if (!confirmDelete) return;

    try {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              CircularProgressIndicator(color: Colors.white),
              SizedBox(width: 10),
              Text('Deleting activity...'),
            ],
          ),
          backgroundColor: Colors.blue,
        ),
      );

      // Call the delete API
      final response = await _apiService.deleteTeacherActivity(
        widget.teacherId, 
        activityId
      );

      // Dismiss the loading snackbar
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      if (response['success'] == true) {
        // Remove from list
        setState(() {
          _activities.removeWhere((activity) => activity['id'] == activityId);
        });
        
        // Call the callback to notify parent
        if (widget.onActivityDeleted != null) {
          widget.onActivityDeleted!();
        }
        
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Activity deleted successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['error'] ?? 'Failed to delete activity'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      // Dismiss the loading snackbar
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  List<dynamic> _getFilteredActivities() {
    List<dynamic> filtered = List.from(_activities);

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((activity) {
        final title = activity['title']?.toString().toLowerCase() ?? '';
        final description = activity['description']?.toString().toLowerCase() ?? '';
        final venue = activity['venue']?.toString().toLowerCase() ?? '';
        final query = _searchQuery.toLowerCase();
        return title.contains(query) || 
               description.contains(query) || 
               venue.contains(query);
      }).toList();
    }

    // Apply type filter
    if (_selectedType != null) {
      filtered = filtered.where((activity) {
        return activity['activity_type'] == _selectedType;
      }).toList();
    }

    // Apply day filter
    if (_selectedDay != null) {
      filtered = filtered.where((activity) {
        return activity['day_of_week'] == _selectedDay;
      }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filteredActivities = _getFilteredActivities();

    return Scaffold(
      appBar: AppBar(
        title: Text('My Activities'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadActivities,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CreateActivityScreen(
                teacherId: widget.teacherId,
                onActivityCreated: _loadActivities,
              ),
            ),
          );
        },
        child: Icon(Icons.add),
        backgroundColor: AppColors.primaryBlue,
      ),
      body: Column(
        children: [
          // Filters
          Container(
            padding: EdgeInsets.all(12),
            color: isDark ? AppColors.darkSurface : Colors.grey.shade50,
            child: Column(
              children: [
                // Search
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search activities...',
                    prefixIcon: Icon(Icons.search),
                    filled: true,
                    fillColor: isDark ? Colors.grey.shade800 : Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
                SizedBox(height: 12),
                
                // Type and Day filters
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedType,
                        decoration: InputDecoration(
                          labelText: 'Type',
                          filled: true,
                          fillColor: isDark ? Colors.grey.shade800 : Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: null,
                            child: Text('All Types'),
                          ),
                          ..._activityTypes.map((type) {
                            return DropdownMenuItem(
                              value: type['value'],
                              child: Text(type['label']),
                            );
                          }),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedType = value;
                          });
                        },
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedDay,
                        decoration: InputDecoration(
                          labelText: 'Day',
                          filled: true,
                          fillColor: isDark ? Colors.grey.shade800 : Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: null,
                            child: Text('All Days'),
                          ),
                          ..._days.map((day) {
                            return DropdownMenuItem(
                              value: day['value'],
                              child: Text(day['label']),
                            );
                          }),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedDay = value;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Activity Count
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Text(
                  '${filteredActivities.length} activities',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white70 : Colors.grey.shade700,
                  ),
                ),
                Spacer(),
                if (_selectedType != null || _selectedDay != null || _searchQuery.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _searchQuery = '';
                        _selectedType = null;
                        _selectedDay = null;
                      });
                    },
                    child: Text('Clear Filters'),
                  ),
              ],
            ),
          ),

          // Activities List
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : _error.isNotEmpty
                    ? Center(child: Text(_error))
                    : filteredActivities.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.sports_soccer, size: 60, color: Colors.grey),
                                SizedBox(height: 16),
                                Text(
                                  'No activities found',
                                  style: TextStyle(fontSize: 16, color: Colors.grey),
                                ),
                                SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => CreateActivityScreen(
                                          teacherId: widget.teacherId,
                                          onActivityCreated: _loadActivities,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Text('Create Your First Activity'),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadActivities,
                            child: ListView.builder(
                              padding: EdgeInsets.all(12),
                              itemCount: filteredActivities.length,
                              itemBuilder: (context, index) {
                                final activity = filteredActivities[index];
                                return _buildActivityCard(activity, isDark);
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> activity, bool isDark) {
    Color getActivityColor(String type) {
      switch (type) {
        case 'sports': return Colors.green;
        case 'club': return Colors.blue;
        case 'event': return Colors.purple;
        default: return Colors.grey;
      }
    }

    String capitalize(String text) {
      if (text.isEmpty) return '';
      return text[0].toUpperCase() + text.substring(1);
    }

    return Card(
      margin: EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with delete button
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: getActivityColor(activity['activity_type']).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    capitalize(activity['activity_type']),
                    style: TextStyle(
                      color: getActivityColor(activity['activity_type']),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                Spacer(),
                IconButton(
                  icon: Icon(Icons.delete_outline, size: 20, color: Colors.red),
                  onPressed: () {
                    _deleteActivity(activity['id'], activity['title'] ?? 'Activity');
                  },
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(),
                ),
              ],
            ),
            SizedBox(height: 8),

            // Title
            Text(
              activity['title'] ?? 'No title',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            SizedBox(height: 4),

            // Description
            Text(
              activity['description'] ?? 'No description',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white70 : Colors.grey.shade700,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 8),

            // Day and Time Row
            Row(
              children: [
                // Day
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    capitalize(activity['day_of_week']),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
                SizedBox(width: 8),
                
                // Time
                Row(
                  children: [
                    Icon(Icons.schedule, size: 14, color: Colors.grey),
                    SizedBox(width: 4),
                    Text(
                      '${activity['start_time']} - ${activity['end_time']}',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 8),

            // Venue
            Row(
              children: [
                Icon(Icons.place, size: 14, color: Colors.grey),
                SizedBox(width: 4),
                Expanded(
                  child: Text(
                    activity['venue'] ?? 'No venue',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),

            // Goal (if exists)
            if (activity['goal'] != null && activity['goal'].toString().isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Divider(),
                  Text(
                    'Goal: ${activity['goal']}',
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: isDark ? Colors.white60 : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),

            // Created Date
            if (activity['created_at'] != null) ...[
              Divider(),
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 12, color: Colors.grey),
                  SizedBox(width: 4),
                  Text(
                    'Created: ${_formatDate(DateTime.parse(activity['created_at']))}',
                    style: TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}