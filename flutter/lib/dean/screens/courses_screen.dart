// lib/dean/screens/courses_screen.dart - COMPLETE CORRECTED VERSION
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/dean/services/dean_api_service.dart';
import 'package:http/http.dart' as http;

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({Key? key}) : super(key: key);

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  final DeanApiService _apiService = DeanApiService();

  List<Map<String, dynamic>> _courses = [];
  Map<String, dynamic> _facultyInfo = {};
  List<Map<String, dynamic>> _teachers = [];
  List<Map<String, dynamic>> _departments = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  int _selectedTab = 0;
  String _searchQuery = '';

  // Form controllers
  final _courseCodeController = TextEditingController();
  final _courseNameController = TextEditingController();
  final _creditsController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  String _selectedHours = '2 Hours';
  String? _selectedLevel;
  String? _selectedDepartment;
  String? _selectedTeacher;

  final List<String> _hoursOptions = [
    '2 Hours',
    '4 Hours',
    '6 Hours',
    '8 Hours',
    '10 Hours'
  ];
  final List<Map<String, String>> _levelOptions = [
    {'value': '100', 'label': '100 Level'},
    {'value': '200', 'label': '200 Level'},
    {'value': '300', 'label': '300 Level'},
    {'value': '400', 'label': '400 Level'},
    {'value': '500', 'label': '500 Level'},
  ];

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  @override
  void dispose() {
    _courseCodeController.dispose();
    _courseNameController.dispose();
    _creditsController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCourses({String? search}) async {
    try {
      setState(() {
        _isLoading = true;
        _hasError = false;
        _errorMessage = '';
      });

      print('📚 Loading courses from backend...');

      // Get dean ID
      final deanId = await _apiService.getCurrentDeanId();
      if (deanId == null) {
        throw Exception('No dean ID found. Please login as a dean.');
      }

      // Build URL for courses endpoint
      final Map<String, String> queryParams = {'dean_id': deanId};
      if (search != null && search.isNotEmpty) queryParams['search'] = search;

      final uri =
          Uri.parse('http://192.168.1.196:8080/api/dean/courses/by-dean/')
              .replace(queryParameters: queryParams);

      print('📡 Request URL: ${uri.toString()}');

      final response = await http.get(uri);

      print('Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true) {
          setState(() {
            _courses = List<Map<String, dynamic>>.from(data['courses'] ?? []);
            _facultyInfo = data['faculty'] ?? {};
            _isLoading = false;
          });
          print('✅ Courses data received: ${_courses.length} courses');
        } else {
          throw Exception(data['error'] ?? 'Failed to load courses');
        }
      } else {
        throw Exception(
            'Failed to load courses. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error loading courses: $e');
      setState(() {
        _hasError = true;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
        _courses = [];
      });
    }
  }

  Future<void> _loadFormData() async {
    try {
      print('📋 Loading form data...');

      // Show loading state
      setState(() {
        _teachers = [];
        _departments = [];
      });

      // Use the DeanApiService method
      final response = await _apiService.getCourseFormData();

      // Ensure we have valid data
      final teachers =
          List<Map<String, dynamic>>.from(response['teachers'] ?? []);
      final departments =
          List<Map<String, dynamic>>.from(response['departments'] ?? []);

      print('📊 Form data loaded:');
      print('   Teachers: ${teachers.length}');
      for (var teacher in teachers.take(3)) {
        print(
            '     - ${teacher['teacher_id']}: ${teacher['full_name']} (ID: ${teacher['id']})');
      }

      print('   Departments: ${departments.length}');
      for (var dept in departments.take(3)) {
        print('     - ${dept['code']}: ${dept['name']} (ID: ${dept['id']})');
      }

      setState(() {
        _teachers = teachers;
        _departments = departments;
      });
    } catch (e) {
      print('❌ Error loading form data: $e');

      // Show error state but don't crash
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Failed to load form data: ${e.toString().replaceAll("Exception: ", "")}'),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 3),
        ),
      );

      // Set empty lists to show placeholders
      setState(() {
        _teachers = [];
        _departments = [];
      });
    }
  }

  Future<void> _createCourse() async {
    try {
      if (_courseCodeController.text.isEmpty ||
          _courseNameController.text.isEmpty ||
          _selectedTeacher == null ||
          _selectedDepartment == null ||
          _selectedLevel == null ||
          _creditsController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please fill all required fields'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Parse credits
      final credits = int.tryParse(_creditsController.text);
      if (credits == null || credits < 1 || credits > 10) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Credits must be a number between 1 and 10'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Use the DeanApiService method
      final response = await _apiService.createCourse(
        code: _courseCodeController.text,
        name: _courseNameController.text,
        teacherId: _selectedTeacher!,
        departmentId: _selectedDepartment!,
        hours: _selectedHours,
        credits: credits,
        level: _selectedLevel!,
      );

      // Clear form
      _courseCodeController.clear();
      _courseNameController.clear();
      _creditsController.clear();
      _selectedHours = '2 Hours';
      _selectedLevel = null;
      _selectedDepartment = null;
      _selectedTeacher = null;

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['message'] ?? 'Course created successfully'),
          backgroundColor: Colors.green,
        ),
      );

      // Reload courses list
      _loadCourses();

      // Switch to view tab
      setState(() {
        _selectedTab = 0;
      });
    } catch (e) {
      print('❌ Error creating course: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString().replaceAll("Exception: ", "")}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _refreshCourses() {
    _loadCourses(search: _searchQuery.isNotEmpty ? _searchQuery : null);
  }

  void _applySearch() {
    final query = _searchController.text.trim();
    setState(() {
      _searchQuery = query;
    });
    _loadCourses(search: query.isNotEmpty ? query : null);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
    });
    _loadCourses();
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
              'Loading courses...',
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
                'Failed to Load Courses',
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
                onPressed: _refreshCourses,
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

  Widget _buildCourseRow(Map<String, dynamic> course) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                        course['code'],
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        course['name'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${course['credits']} Credits',
                    style: TextStyle(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _buildCourseDetail(
                  Icons.person,
                  course['teacher']?['full_name'] ?? 'Unknown Teacher',
                ),
                _buildCourseDetail(
                  Icons.school,
                  course['department']?['name'] ?? 'Unknown Department',
                ),
                _buildCourseDetail(
                  Icons.schedule,
                  course['hours'] ?? 'N/A',
                ),
                _buildCourseDetail(
                  Icons.grade,
                  'Year ${course['level']?.toString().characters.first ?? '1'}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseDetail(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            color: Colors.grey.shade700,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    String? hint,
    TextInputType keyboardType = TextInputType.text,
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
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          keyboardType: keyboardType,
        ),
      ],
    );
  }

  Widget _buildSimpleDropdown(
    String label,
    String? value,
    List<Map<String, dynamic>> options,
    Function(String?) onChanged, {
    bool isRequired = true,
  }) {
    // Create unique items by using ID as value
    final uniqueOptions = <Map<String, dynamic>>[];
    final seenIds = <String>{};

    for (final option in options) {
      final id = option['id']?.toString();
      if (id != null && !seenIds.contains(id)) {
        seenIds.add(id);
        uniqueOptions.add(option);
      }
    }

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
            items: uniqueOptions.map((option) {
              final id = option['id']?.toString() ?? '';
              final displayText = option['display'] ??
                  '${option['code'] ?? ''} - ${option['name'] ?? ''}'.trim();
              if (displayText.isEmpty) {
                return DropdownMenuItem<String>(
                  value: id,
                  child: Text('ID: $id'),
                );
              }
              return DropdownMenuItem<String>(
                value: id,
                child: Text(displayText),
              );
            }).toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildHoursDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hours per week *',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade400),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButton<String>(
            value: _selectedHours,
            isExpanded: true,
            underline: const SizedBox(),
            hint: const Text(
              'Select Hours',
              style: TextStyle(color: Colors.grey),
            ),
            items: _hoursOptions.map((hour) {
              return DropdownMenuItem<String>(
                value: hour,
                child: Text(hour),
              );
            }).toList(),
            onChanged: (value) {
              print('✅ Hours selected: $value');
              setState(() {
                _selectedHours = value!;
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLevelDropdown() {
    // Create unique level options
    final uniqueLevels = <Map<String, String>>[];
    final seenValues = <String>{};

    for (final level in _levelOptions) {
      final value = level['value'];
      if (value != null && !seenValues.contains(value)) {
        seenValues.add(value);
        uniqueLevels.add(level);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Level *',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade400),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButton<String>(
            value: _selectedLevel,
            isExpanded: true,
            underline: const SizedBox(),
            hint: const Text(
              'Select Level',
              style: TextStyle(color: Colors.grey),
            ),
            items: uniqueLevels.map((level) {
              final value = level['value'] ?? '';
              final label = level['label'] ?? value;
              return DropdownMenuItem<String>(
                value: value,
                child: Text(label),
              );
            }).toList(),
            onChanged: (value) {
              print('✅ Level selected: $value');
              setState(() {
                _selectedLevel = value;
              });
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading && _selectedTab == 0 && _courses.isEmpty) {
      return _buildLoadingScreen();
    }

    if (_hasError && _selectedTab == 0) {
      return _buildErrorScreen();
    }

    return DefaultTabController(
      length: 2,
      initialIndex: _selectedTab,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Course Management'),
          bottom: TabBar(
            onTap: (index) {
              setState(() {
                _selectedTab = index;
                if (index == 1 && _teachers.isEmpty && _departments.isEmpty) {
                  _loadFormData();
                }
              });
            },
            tabs: const [
              Tab(text: 'View Courses'),
              Tab(text: 'Add Course'),
            ],
            labelColor: Colors.white, // active tab text color
            unselectedLabelColor: Colors.white70, // inactive tab text color
            indicatorColor: Colors.white, // underline indicator color
          ),
          actions: _selectedTab == 0
              ? [
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _refreshCourses,
                    tooltip: 'Refresh',
                  ),
                ]
              : null,
        ),
        body: TabBarView(
          children: [
            // View Courses Tab
            Column(
              children: [
                // Header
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
                                  'Course Management',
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
                                      : 'View and manage courses',
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Search Bar
                      Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.grey.shade800
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  hintText: 'Search by course code or name...',
                                  border: InputBorder.none,
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: _searchQuery.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear),
                                          onPressed: _clearSearch,
                                        )
                                      : null,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                ),
                                onChanged: (value) {
                                  if (value.isEmpty) {
                                    _applySearch();
                                  }
                                },
                                onSubmitted: (_) => _applySearch(),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Stats
                      if (!_isLoading)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryBlue.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.book, size: 14),
                                    const SizedBox(width: 4),
                                    Text('${_courses.length} Courses'),
                                  ],
                                ),
                              ),
                              if (_searchQuery.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.search, size: 14),
                                      const SizedBox(width: 4),
                                      Text('Search: "$_searchQuery"'),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

                // Courses List
                if (_isLoading && _courses.isEmpty)
                  const Expanded(
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_courses.isEmpty)
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.book,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No courses found for "$_searchQuery"'
                                : 'No courses found',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'Try a different search term'
                                : 'Courses will appear here once added',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async => _refreshCourses(),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: _courses.length,
                        itemBuilder: (context, index) {
                          return _buildCourseRow(_courses[index]);
                        },
                      ),
                    ),
                  ),
              ],
            ),

            // Add Course Tab
            SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add New Course',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Fill in the form below to add a new course to the system',
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Course Information
                  Card(
                    color: Colors.blue[50],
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
                              color: AppColors.primaryBlue,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  'Course Code',
                                  _courseCodeController,
                                  hint: 'e.g., CSC101',
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildTextField(
                                  'Course Name',
                                  _courseNameController,
                                  hint: 'e.g., Introduction to Programming',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Course Details
                  Card(
                    color: Colors.yellow[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Course Details',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange[800],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  'Credits',
                                  _creditsController,
                                  hint: '3',
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildHoursDropdown(),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Assignment & Enrollment
                  Card(
                    color: Colors.blue[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Assignment & Enrollment',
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
                                child: _departments.isEmpty
                                    ? Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Department *',
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500),
                                          ),
                                          const SizedBox(height: 8),
                                          Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              border: Border.all(
                                                  color: Colors.grey.shade400),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(Icons.info,
                                                    color: Colors.orange,
                                                    size: 16),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    'Loading departments...',
                                                    style: TextStyle(
                                                        color: Colors
                                                            .grey.shade600),
                                                  ),
                                                ),
                                                const SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child:
                                                      CircularProgressIndicator(
                                                          strokeWidth: 2),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      )
                                    : _buildSimpleDropdown(
                                        'Department',
                                        _selectedDepartment,
                                        _departments,
                                        (value) {
                                          print(
                                              '✅ Department selected: $value');
                                          setState(() {
                                            _selectedDepartment = value;
                                          });
                                        },
                                      ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _teachers.isEmpty
                                    ? Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Teacher *',
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500),
                                          ),
                                          const SizedBox(height: 8),
                                          Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              border: Border.all(
                                                  color: Colors.grey.shade400),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(Icons.info,
                                                    color: Colors.orange,
                                                    size: 16),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    'Loading teachers...',
                                                    style: TextStyle(
                                                        color: Colors
                                                            .grey.shade600),
                                                  ),
                                                ),
                                                const SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child:
                                                      CircularProgressIndicator(
                                                          strokeWidth: 2),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      )
                                    : _buildSimpleDropdown(
                                        'Teacher',
                                        _selectedTeacher,
                                        _teachers,
                                        (value) {
                                          print('✅ Teacher selected: $value');
                                          setState(() {
                                            _selectedTeacher = value;
                                          });
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Level
                  Card(
                    color: Colors.yellow[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Course Level',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange[800],
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildLevelDropdown(),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _createCourse,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryYellow,
                        foregroundColor: Colors.black,
                      ),
                      child: const Text(
                        'Add Course',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Note
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info, color: Colors.blue.shade700, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Course will be added to ${_facultyInfo['name'] ?? 'your faculty'}',
                            style: TextStyle(
                              color: Colors.grey.shade700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
