// lib/dean/screens/timetable_screen.dart - COMPLETE CORRECTED VERSION
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/dean/services/dean_api_service.dart';
import 'package:http/http.dart' as http;

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({Key? key}) : super(key: key);

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  final DeanApiService _apiService = DeanApiService();
  int _selectedTab = 0; // 0 for add, 1 for view

  // Data
  List<Map<String, dynamic>> _timetableEntries = [];
  List<Map<String, dynamic>> _courses = [];
  Map<String, dynamic> _facultyInfo = {};
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';

  // Form controllers
  String _selectedDay = 'Tuesday';
  String _selectedTimeSlot = '08:00-10:00';
  List<String> _selectedCourses = [];
  final _hallController = TextEditingController();

  // Options
  final List<String> _days = [
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday'
  ];

  final List<String> _timeSlots = [
    '08:00-10:00',
    '10:00-12:00',
    '13:00-15:00',
    '15:00-17:00'
  ];

  @override
  void initState() {
    super.initState();
    _loadTimetable();
    _loadCourses();
  }

  @override
  void dispose() {
    _hallController.dispose();
    super.dispose();
  }

  Future<void> _loadTimetable() async {
    try {
      setState(() {
        _isLoading = true;
        _hasError = false;
        _errorMessage = '';
      });

      print('📅 Loading timetable from backend...');

      // Get dean ID
      final deanId = await _apiService.getCurrentDeanId();
      if (deanId == null) {
        throw Exception('No dean ID found. Please login as a dean.');
      }

      // Build URL for timetable endpoint
      final uri = Uri.parse('http://192.168.1.196:8080/api/dean/timetable/')
          .replace(queryParameters: {'dean_id': deanId});

      print('📡 Request URL: ${uri.toString()}');

      final response = await http.get(uri);

      print('Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true) {
          setState(() {
            _timetableEntries =
                List<Map<String, dynamic>>.from(data['timetable'] ?? []);
            _facultyInfo = data['faculty'] ?? {};
            _isLoading = false;
          });
          print(
              '✅ Timetable data received: ${_timetableEntries.length} entries');
        } else {
          throw Exception(data['error'] ?? 'Failed to load timetable');
        }
      } else {
        throw Exception(
            'Failed to load timetable. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error loading timetable: $e');
      setState(() {
        _hasError = true;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
        _timetableEntries = [];
      });
    }
  }

  Future<void> _loadCourses() async {
    try {
      // Get courses from the backend
      final response = await _apiService.getCurrentDeanCourses();
      final courses =
          List<Map<String, dynamic>>.from(response['courses'] ?? []);

      setState(() {
        _courses = courses;
      });
      print('✅ Courses loaded: ${_courses.length} courses');
    } catch (e) {
      print('⚠️ Error loading courses: $e');
      // Continue with empty courses list
    }
  }

  Future<void> _addTimetableEntry() async {
    try {
      if (_selectedCourses.isEmpty || _hallController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Please fill all fields and select at least one course'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Get faculty ID
      final faculty = await _apiService.getCurrentDeanFaculty();
      final facultyId = faculty['id'];

      if (facultyId == null) {
        throw Exception('Faculty ID not found');
      }

      // Prepare timetable data
      final timetableData = {
        'faculty_id': facultyId,
        'day': _selectedDay,
        'time_slot': _selectedTimeSlot,
        'hall': _hallController.text,
        'course_ids': _selectedCourses,
      };

      print('📝 Adding timetable entry: $_selectedDay $_selectedTimeSlot');

      final response = await http.post(
        Uri.parse('http://192.168.1.196:8080/api/dean/timetable/add/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(timetableData),
      );

      print('Response status: ${response.statusCode}');

      if (response.statusCode == 201) {
        final data = json.decode(response.body);

        if (data['success'] == true) {
          // Clear form
          _hallController.clear();
          _selectedCourses.clear();

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text(data['message'] ?? 'Timetable entry added successfully'),
              backgroundColor: Colors.green,
            ),
          );

          // Reload timetable
          _loadTimetable();

          // Switch to view tab
          setState(() {
            _selectedTab = 1;
          });
        } else {
          throw Exception(data['error'] ?? 'Failed to add timetable entry');
        }
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ??
            'Failed to add timetable entry. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error adding timetable entry: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString().replaceAll("Exception: ", "")}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteTimetableEntry(String entryId) async {
    try {
      print('🗑️ Deleting timetable entry: $entryId');

      final response = await http.delete(
        Uri.parse(
            'http://192.168.1.196:8080/api/dean/timetable/$entryId/delete/'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true) {
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(data['message'] ?? 'Timetable entry deleted'),
              backgroundColor: Colors.green,
            ),
          );

          // Reload timetable
          _loadTimetable();
        } else {
          throw Exception(data['error'] ?? 'Failed to delete timetable entry');
        }
      } else {
        throw Exception(
            'Failed to delete timetable entry. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error deleting timetable entry: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString().replaceAll("Exception: ", "")}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Group timetable by day and time
  Map<String, Map<String, List<Map<String, dynamic>>>> _getGroupedTimetable() {
    final grouped = <String, Map<String, List<Map<String, dynamic>>>>{};

    for (final entry in _timetableEntries) {
      final day = entry['day'];
      final timeSlot = entry['time_slot'] ?? entry['timeSlot'];

      if (!grouped.containsKey(day)) {
        grouped[day] = {};
      }

      if (!grouped[day]!.containsKey(timeSlot)) {
        grouped[day]![timeSlot] = [];
      }

      grouped[day]![timeSlot]!.add(entry);
    }

    return grouped;
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(
              'Loading timetable...',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 20),
              const Text(
                'Failed to Load Timetable',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  _errorMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _loadTimetable,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                ),
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    String? value,
    List<String> options,
    Function(String?) onChanged, {
    bool isRequired = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(color: Colors.red),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade400),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            underline: const SizedBox(),
            hint: Text(
              'Select $label',
              style: TextStyle(color: Colors.grey.shade500),
            ),
            items: options.map((option) {
              return DropdownMenuItem<String>(
                value: option,
                child: Text(option),
              );
            }).toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildCourseMultiSelect() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Courses *',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade400),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_courses.isEmpty)
                Row(
                  children: [
                    const Icon(Icons.info, color: Colors.orange, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Loading courses...',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ),
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ],
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _courses.map((course) {
                    final courseId = course['id']?.toString() ?? '';
                    final isSelected = _selectedCourses.contains(courseId);
                    final courseCode = course['code'] ?? '';
                    final courseName = course['name'] ?? '';

                    return ChoiceChip(
                      label: Text('$courseCode - $courseName'),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedCourses.add(courseId);
                          } else {
                            _selectedCourses.remove(courseId);
                          }
                        });
                      },
                      selectedColor: AppColors.primaryBlue.withOpacity(0.2),
                      backgroundColor: Colors.grey.shade200,
                      labelStyle: TextStyle(
                        color:
                            isSelected ? AppColors.primaryBlue : Colors.black,
                      ),
                    );
                  }).toList(),
                ),
              if (_selectedCourses.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'Selected: ${_selectedCourses.length} course(s)',
                    style: TextStyle(
                      color: Colors.green.shade700,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading && _selectedTab == 1 && _timetableEntries.isEmpty) {
      return _buildLoadingScreen();
    }

    if (_hasError && _selectedTab == 1) {
      return _buildErrorScreen();
    }

    final groupedTimetable = _getGroupedTimetable();

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Timetable Management',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _facultyInfo['name'] != null
                                ? 'Faculty: ${_facultyInfo['name']}'
                                : 'Add and manage class schedules',
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: _loadTimetable,
                      tooltip: 'Refresh Timetable',
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Tab buttons
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => setState(() => _selectedTab = 0),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedTab == 0
                          ? AppColors.primaryYellow
                          : Colors.grey[300],
                      foregroundColor:
                          _selectedTab == 0 ? Colors.black : Colors.grey,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Add Course'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => setState(() => _selectedTab = 1),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedTab == 1
                          ? AppColors.primaryYellow
                          : Colors.grey[300],
                      foregroundColor:
                          _selectedTab == 1 ? Colors.black : Colors.grey,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('View Timetable'),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          Expanded(
            child: _selectedTab == 0
                ? _buildAddCourseTab()
                : _buildViewTimetableTab(groupedTimetable),
          ),
        ],
      ),
    );
  }

  Widget _buildAddCourseTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: [
          // Schedule Details
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Schedule Course Details',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDropdown(
                          'Day',
                          _selectedDay,
                          _days,
                          (value) => setState(() => _selectedDay = value!),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildDropdown(
                          'Time Slot',
                          _selectedTimeSlot,
                          _timeSlots,
                          (value) => setState(() => _selectedTimeSlot = value!),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Course Information
          Card(
            color: Colors.yellow[50],
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Course Information',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange[800],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Courses selection
                  _buildCourseMultiSelect(),

                  const SizedBox(height: 16),

                  // Hall input
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hall *',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _hallController,
                        decoration: InputDecoration(
                          hintText: 'e.g., G4, Lecture Hall 1',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _addTimetableEntry,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryYellow,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text(
                        'Add to Timetable',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  // Note
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info, color: Colors.blue.shade700, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'You can select multiple courses for the same time slot',
                            style: TextStyle(
                              color: Colors.grey.shade700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewTimetableTab(
    Map<String, Map<String, List<Map<String, dynamic>>>> groupedTimetable,
  ) {
    if (_timetableEntries.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.schedule,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 20),
            const Text(
              'No Timetable Entries',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Add timetable entries using the "Add Course" tab',
              style: TextStyle(
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: [
          // Timetable Table
          Table(
            border: TableBorder.all(color: Colors.grey[300]!),
            columnWidths: const {
              0: FlexColumnWidth(1),
              1: FlexColumnWidth(1.5),
              2: FlexColumnWidth(3),
            },
            children: [
              TableRow(
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Text(
                      'Day',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Text(
                      'Time',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Text(
                      'Courses',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Timetable Rows
          for (final day in _days)
            if (groupedTimetable.containsKey(day))
              for (final timeSlot in _timeSlots)
                if (groupedTimetable[day]!.containsKey(timeSlot))
                  for (final entry in groupedTimetable[day]![timeSlot]!)
                    Table(
                      border: TableBorder(
                        horizontalInside: BorderSide(color: Colors.grey[300]!),
                        verticalInside: BorderSide(color: Colors.grey[300]!),
                        bottom: BorderSide(color: Colors.grey[300]!),
                      ),
                      columnWidths: const {
                        0: FlexColumnWidth(1),
                        1: FlexColumnWidth(1.5),
                        2: FlexColumnWidth(3),
                      },
                      children: [
                        TableRow(
                          children: [
                            // Day Cell
                            Container(
                              padding: const EdgeInsets.all(12),
                              color: Colors.blue[50],
                              child: Center(
                                child: Text(
                                  day,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),

                            // Time Slot Cell
                            Container(
                              padding: const EdgeInsets.all(12),
                              color: Colors.yellow[50],
                              child: Center(
                                child: Text(
                                  timeSlot,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),

                            // Courses Cell
                            Container(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                children: [
                                  // Hall info
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8.0),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade100,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              'Hall: ${entry['hall']}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.blue,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Courses list
                                  for (final course in entry['courses'] ?? [])
                                    Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 8.0),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Card(
                                              color: Colors.grey[50],
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.all(8.0),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      course['code'] ?? 'N/A',
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: Colors.blue,
                                                      ),
                                                    ),
                                                    Text(
                                                      course['name'] ?? 'N/A',
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                    if (course['teacher'] !=
                                                        null)
                                                      Text(
                                                        'Teacher: ${course['teacher']['full_name']}',
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                          color: Colors.grey,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete,
                                                color: Colors.red),
                                            onPressed: () {
                                              final entryId =
                                                  entry['id']?.toString();
                                              if (entryId != null) {
                                                _deleteTimetableEntry(entryId);
                                              }
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
        ],
      ),
    );
  }
}
