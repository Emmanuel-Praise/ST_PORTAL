// lib/dean/screens/teachers_screen.dart - COMPLETE VERSION WITH BACKEND INTEGRATION
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/dean/services/dean_api_service.dart';
import 'package:catuc/services/auth_service.dart';

class TeachersScreen extends StatefulWidget {
  const TeachersScreen({Key? key}) : super(key: key);

  @override
  State<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeachersScreenState extends State<TeachersScreen> {
  final DeanApiService _apiService = DeanApiService();
  final AuthService _authService = AuthService();

  List<Map<String, dynamic>> _teachers = [];
  Map<String, dynamic> _facultyInfo = {};
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  String _searchQuery = '';

  // Filters
  String? _selectedGender;
  bool _searchActive = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadTeachers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTeachers({String? search, String? gender}) async {
    try {
      setState(() {
        _isLoading = true;
        _hasError = false;
        _errorMessage = '';
      });

      print('👨‍🏫 Loading teachers from backend...');

      // Debug: print current user info
      await _apiService.debugSavedData();

      // Get dean ID
      final deanId = await _apiService.getCurrentDeanId();
      if (deanId == null) {
        throw Exception('No dean ID found. Please login as a dean.');
      }

      print('🔍 Using dean ID: $deanId');

      // Try method 1: Use the new endpoint
      try {
        final response = await _apiService.getCurrentDeanTeachers(
          search: search,
          gender: gender,
        );

        print('✅ Teachers data received successfully');
        print('Faculty: ${response['faculty']?['name']}');
        print('Total: ${response['total']}');

        setState(() {
          _teachers =
              List<Map<String, dynamic>>.from(response['teachers'] ?? []);
          _facultyInfo = response['faculty'] ?? {};
          _isLoading = false;
        });

        return; // Success, exit the method
      } catch (e) {
        print('⚠️ Method 1 failed: $e');
        // Continue to method 2
      }

      // Method 2: Use the simpler approach
      try {
        print('🔄 Trying alternative method...');
        final response =
            await _apiService.getTeachersSimple(deanId, search: search);

        setState(() {
          _teachers =
              List<Map<String, dynamic>>.from(response['teachers'] ?? []);
          _facultyInfo = response['faculty'] ?? {};
          _isLoading = false;
        });

        return; // Success
      } catch (e) {
        print('⚠️ Method 2 failed: $e');
        // Continue to method 3
      }

      // Method 3: Use getTeachersForCurrentFaculty
      try {
        print('🔄 Trying third method...');
        final response =
            await _apiService.getTeachersForCurrentFaculty(search: search);

        setState(() {
          _teachers =
              List<Map<String, dynamic>>.from(response['teachers'] ?? []);
          _facultyInfo = response['faculty'] ?? {};
          _isLoading = false;
        });

        return; // Success
      } catch (e) {
        print('❌ All methods failed: $e');
        throw Exception(
            'Failed to load teachers using all available methods: $e');
      }
    } catch (e) {
      print('❌ Error loading teachers: $e');
      setState(() {
        _hasError = true;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
        _teachers = [];
      });
    }
  }

  Future<void> _refreshTeachers() async {
    await _loadTeachers(search: _searchQuery.isNotEmpty ? _searchQuery : null);
  }

  void _applySearch() {
    final query = _searchController.text.trim();
    setState(() {
      _searchQuery = query;
      _searchActive = query.isNotEmpty;
    });
    _loadTeachers(search: query.isNotEmpty ? query : null);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _searchActive = false;
      _selectedGender = null;
    });
    _loadTeachers();
  }

  void _applyGenderFilter(String? gender) {
    setState(() {
      _selectedGender = gender;
    });
  }

  List<Map<String, dynamic>> get _filteredTeachers {
    if (_selectedGender == null) return _teachers;

    return _teachers.where((teacher) {
      return teacher['gender'] == _selectedGender;
    }).toList();
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 20),
                  Text(
                    'Loading teachers...',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Faculty: ${_facultyInfo['name'] ?? 'Loading...'}',
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 14,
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

  Widget _buildErrorScreen() {
    return Scaffold(
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 64, color: Colors.red),
                    const SizedBox(height: 20),
                    const Text(
                      'Failed to Load Teachers',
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton(
                          onPressed: _refreshTeachers,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 30,
                              vertical: 12,
                            ),
                          ),
                          child: const Text('Try Again'),
                        ),
                        const SizedBox(width: 10),
                        TextButton(
                          onPressed: () => Navigator.maybePop(context),
                          child: const Text('Go Back'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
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
                      'Teachers',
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
                          : 'View teacher records',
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
                onPressed: _refreshTeachers,
                tooltip: 'Refresh',
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Search Bar
          Container(
            decoration: BoxDecoration(
              color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search by name, ID, or email...',
                      border: InputBorder.none,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchActive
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
                IconButton(
                  icon: const Icon(Icons.filter_list),
                  onPressed: _showFilterDialog,
                  tooltip: 'Filters',
                ),
              ],
            ),
          ),

          // Stats
          if (!_isLoading && !_hasError)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                spacing: 8, // Horizontal space between chips
                runSpacing: 8, // Vertical space if chips wrap to next line
                children: [
                  _buildStatChip(
                    icon: Icons.people,
                    label: '${_teachers.length} Teachers',
                  ),
                  if (_searchActive || _selectedGender != null)
                    _buildStatChip(
                      icon: Icons.filter_alt,
                      label: '${_filteredTeachers.length} Filtered',
                      color: AppColors.primaryBlue.withOpacity(0.2),
                    ),
                  if (_searchActive)
                    _buildStatChip(
                      icon: Icons.search,
                      label: 'Search: "$_searchQuery"',
                      color: Colors.orange.withOpacity(0.2),
                    ),
                  if (_selectedGender != null)
                    _buildStatChip(
                      icon: _selectedGender == 'M' ? Icons.male : Icons.female,
                      label:
                          _selectedGender == 'M' ? 'Male only' : 'Female only',
                      color: _selectedGender == 'M'
                          ? Colors.blue.withOpacity(0.2)
                          : Colors.pink.withOpacity(0.2),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatChip({
    required IconData icon,
    required String label,
    Color? color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color ?? Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildTeacherCard(Map<String, dynamic> teacher, bool isDark) {
    final title = teacher['title']?.toString() ?? '';
    final firstName = teacher['first_name']?.toString() ?? '';
    final lastName = teacher['last_name']?.toString() ?? '';
    final teacherId = teacher['teacher_id']?.toString() ?? 'N/A';
    final email = teacher['email']?.toString() ?? '';
    final phone = teacher['phone']?.toString() ?? '';
    final gender = teacher['gender']?.toString() ?? 'M';
    final facultyName = teacher['faculty_name']?.toString() ?? 'Faculty';

    final initials =
        '${firstName.isNotEmpty ? firstName[0] : ''}${lastName.isNotEmpty ? lastName[0] : ''}';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _showTeacherDetails(teacher),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primaryBlue,
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Teacher Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$title $firstName $lastName',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.lightTextPrimary,
                            ),
                          ),
                        ),
                        Icon(
                          gender == 'M' ? Icons.male : Icons.female,
                          color: gender == 'M' ? Colors.blue : Colors.pink,
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Teacher ID
                    Row(
                      children: [
                        Icon(Icons.badge,
                            size: 14, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        Text(
                          teacherId,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Email
                    Row(
                      children: [
                        Icon(Icons.email,
                            size: 14, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            email,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 13,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Phone
                    Row(
                      children: [
                        Icon(Icons.phone,
                            size: 14, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        Text(
                          phone,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),

                    // Faculty
                    if (facultyName.isNotEmpty && facultyName != 'Faculty')
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          children: [
                            Icon(Icons.school,
                                size: 14, color: Colors.grey.shade600),
                            const SizedBox(width: 4),
                            Text(
                              facultyName,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              // View Details Icon
              Icon(
                Icons.chevron_right,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.school,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 20),
          Text(
            _searchActive
                ? 'No teachers found for "$_searchQuery"'
                : 'No teachers found',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _searchActive
                ? 'Try a different search term'
                : 'Teachers will appear here once added to your faculty',
            style: TextStyle(
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          if (_searchActive)
            ElevatedButton.icon(
              onPressed: _clearSearch,
              icon: const Icon(Icons.clear_all),
              label: const Text('Clear Search'),
            ),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Filter Teachers'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Gender',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _selectedGender == null,
                    onSelected: (_) {
                      _applyGenderFilter(null);
                      Navigator.pop(context);
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Row(
                      children: [
                        Icon(Icons.male, size: 16),
                        SizedBox(width: 4),
                        Text('Male'),
                      ],
                    ),
                    selected: _selectedGender == 'M',
                    onSelected: (_) {
                      _applyGenderFilter('M');
                      Navigator.pop(context);
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Row(
                      children: [
                        Icon(Icons.female, size: 16),
                        SizedBox(width: 4),
                        Text('Female'),
                      ],
                    ),
                    selected: _selectedGender == 'F',
                    onSelected: (_) {
                      _applyGenderFilter('F');
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() {
                  _selectedGender = null;
                });
                Navigator.pop(context);
              },
              child: const Text('Clear All'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
              ),
              child: const Text('Apply'),
            ),
          ],
        );
      },
    );
  }

  void _showTeacherDetails(Map<String, dynamic> teacher) async {
    final teacherId = teacher['teacher_id']?.toString() ?? '';

    try {
      // Fetch detailed teacher information
      final response = await _apiService.getTeacherDetails(teacherId);
      final teacherData = response['teacher'];

      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: Text(teacherData['full_name'] ?? 'Teacher Details'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDetailRow('Teacher ID', teacherData['teacher_id']),
                  _buildDetailRow('Title', teacherData['title']),
                  _buildDetailRow('First Name', teacherData['first_name']),
                  _buildDetailRow('Last Name', teacherData['last_name']),
                  _buildDetailRow('Gender',
                      teacherData['gender'] == 'M' ? 'Male' : 'Female'),
                  _buildDetailRow('Email', teacherData['email']),
                  _buildDetailRow('Phone', teacherData['phone']?.toString()),
                  _buildDetailRow('Faculty', teacherData['faculty_name']),
                  _buildDetailRow(
                      'Joined',
                      teacherData['created_at'] != null
                          ? DateTime.parse(teacherData['created_at'])
                              .toString()
                              .split(' ')[0]
                          : 'N/A'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      // Fallback to basic info if details fetch fails
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: Text(
                '${teacher['title']} ${teacher['first_name']} ${teacher['last_name']}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow('Teacher ID', teacher['teacher_id']),
                _buildDetailRow('Email', teacher['email']),
                _buildDetailRow('Phone', teacher['phone']?.toString()),
                _buildDetailRow(
                    'Gender', teacher['gender'] == 'M' ? 'Male' : 'Female'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    }
  }

  Widget _buildDetailRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value ?? 'N/A',
            style: const TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return _buildLoadingScreen();
    }

    if (_hasError) {
      return _buildErrorScreen();
    }

    return Scaffold(
      body: Column(
        children: [
          _buildHeader(),
          if (_filteredTeachers.isEmpty)
            Expanded(
              child: _buildEmptyState(),
            )
          else
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshTeachers,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: _filteredTeachers.length,
                  itemBuilder: (context, index) {
                    return _buildTeacherCard(_filteredTeachers[index], isDark);
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
