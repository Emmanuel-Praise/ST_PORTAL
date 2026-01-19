// lib/dean/screens/students_screen.dart - COMPLETE CORRECTED VERSION
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/dean/services/dean_api_service.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({Key? key}) : super(key: key);

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final DeanApiService _apiService = DeanApiService();
  List<dynamic> _students = [];
  bool _isLoading = true;
  bool _isSearching = false;
  String _error = '';
  String _searchQuery = '';
  int? _selectedDepartmentId;
  String? _selectedLevel;
  List<dynamic> _departments = [];
  List<dynamic> _levels = [];
  String _facultyName = 'Faculty';
  int _totalStudents = 0;
  final TextEditingController _searchController = TextEditingController();

  // For department dropdown - we'll use index-based approach to avoid duplicate IDs
  List<Map<String, dynamic>> _uniqueDepartments = [];
  int? _selectedDepartmentIndex; // Store index instead of ID

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStudents({bool updateDepartmentId = true}) async {
    try {
      setState(() {
        if (_searchQuery.isEmpty) {
          _isLoading = true;
        } else {
          _isSearching = true;
        }
        _error = '';
      });

      print('🔄 Loading students data...');

      // Update department ID BEFORE making the API call
      if (updateDepartmentId) {
        if (_selectedDepartmentIndex != null &&
            _selectedDepartmentIndex! < _uniqueDepartments.length) {
          final selectedDept = _uniqueDepartments[_selectedDepartmentIndex!];
          final id =
              int.tryParse(selectedDept['department__id']?.toString() ?? '0');
          _selectedDepartmentId = id == 0 ? null : id;
          print(
              '🔍 Updated department ID: $_selectedDepartmentId (from index: $_selectedDepartmentIndex)');
        } else {
          _selectedDepartmentId = null;
          print('🔍 No department selected');
        }
      }

      // Get students for current dean's faculty
      final data = await _apiService.getStudentsForCurrentFaculty(
        search: _searchQuery.isNotEmpty ? _searchQuery : null,
        departmentId: _selectedDepartmentId,
        level: _selectedLevel,
      );

      print(
          '✅ Students data received: ${data['students']?.length ?? 0} students');
      print(
          '📊 Filter applied - Department ID: $_selectedDepartmentId, Level: $_selectedLevel, Search: $_searchQuery');

      // Get faculty name from response
      final faculty = data['faculty'] ?? {};
      final facultyName = faculty['name']?.toString() ?? 'Faculty';

      // Process departments to remove duplicates
      final rawDepartments = data['filters']?['departments'] ?? [];
      _uniqueDepartments = _createUniqueDepartments(rawDepartments);

      // Preserve the selected department index after reload
      if (_selectedDepartmentIndex != null) {
        // Find if the selected department still exists in the new list
        bool found = false;
        for (var i = 0; i < _uniqueDepartments.length; i++) {
          final dept = _uniqueDepartments[i];
          if (dept['unique_key'] == _selectedDepartmentIndex) {
            // Update to new index if needed
            if (i != _selectedDepartmentIndex) {
              setState(() {
                _selectedDepartmentIndex = i;
              });
            }
            found = true;
            break;
          }
        }

        if (!found) {
          // Selected department no longer exists (maybe filtered out)
          setState(() {
            _selectedDepartmentIndex = null;
            _selectedDepartmentId = null;
          });
        }
      }

      setState(() {
        _students = data['students'] ?? [];
        _departments = rawDepartments;
        _levels = data['filters']?['levels'] ?? [];
        _totalStudents = data['total_students'] ?? _students.length;
        _facultyName = facultyName;
        _isLoading = false;
        _isSearching = false;
      });
    } catch (e) {
      print('❌ Error loading students: $e');
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
        _isSearching = false;
      });
    }
  }

  List<Map<String, dynamic>> _createUniqueDepartments(
      List<dynamic> rawDepartments) {
    final uniqueDepartments = <Map<String, dynamic>>[];
    final seenIds = <String>{};

    for (var dept in rawDepartments) {
      final id = dept['department__id']?.toString() ?? '0';
      final name = dept['department__name']?.toString() ?? 'Unknown Department';

      // Create a unique key combining ID and name
      final uniqueKey = '$id-$name';

      if (!seenIds.contains(uniqueKey)) {
        seenIds.add(uniqueKey);
        uniqueDepartments.add({
          'department__id': id,
          'department__name': name,
          'unique_key': uniqueKey,
        });
      }
    }

    print(
        '✅ Created ${uniqueDepartments.length} unique departments from ${rawDepartments.length} raw');
    return uniqueDepartments;
  }

  void _logDepartmentData() {
    print('🔍 Department Data:');
    for (var i = 0; i < _uniqueDepartments.length; i++) {
      final dept = _uniqueDepartments[i];
      print(
          '  [$i] ID: ${dept['department__id']}, Name: ${dept['department__name']}');
    }
    print('Selected department index: $_selectedDepartmentIndex');
    print('Selected department ID: $_selectedDepartmentId');
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = '';
      _searchController.clear();
      _selectedDepartmentIndex = null;
      _selectedDepartmentId = null;
      _selectedLevel = null;
    });
    _loadStudents();
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
    // Debounce search - reload after user stops typing for 500ms
    Future.delayed(const Duration(milliseconds: 500), () {
      if (_searchQuery == value) {
        _loadStudents();
      }
    });
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(
              'Loading students...',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Faculty: $_facultyName',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 20),
              const Text(
                'Failed to Load Students',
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
                  _error,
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
                    onPressed: _loadStudents,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 30, vertical: 12),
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
    );
  }

  Widget _buildEmptyScreen() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStudents,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFiltersSection(),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.school, size: 80, color: Colors.grey),
                  const SizedBox(height: 20),
                  const Text(
                    'No Students Found',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Faculty: $_facultyName',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  if (_searchQuery.isNotEmpty)
                    Text(
                      'Search: "$_searchQuery"',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  const SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: _clearFilters,
                    child: const Text('Clear Filters'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersSection() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      color: isDark ? Colors.grey[900] : Colors.grey[100],
      child: Column(
        children: [
          // Search Bar
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by name, matricule, or email...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty || _isSearching
                  ? IconButton(
                      icon: _isSearching
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              filled: true,
              fillColor: isDark ? Colors.grey[800] : Colors.white,
            ),
            onChanged: _onSearchChanged,
          ),

          const SizedBox(height: 12),

          // Filters Row
          Row(
            children: [
// In _buildFiltersSection(), update the department dropdown:
              Expanded(
                child: DropdownButtonFormField<int?>(
                  value: _selectedDepartmentIndex,
                  decoration: InputDecoration(
                    labelText: 'Department',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: isDark ? Colors.grey[800] : Colors.white,
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All Departments'),
                    ),
                    ..._uniqueDepartments.asMap().entries.map((entry) {
                      final index = entry.key;
                      final dept = entry.value;
                      final name =
                          dept['department__name']?.toString() ?? 'Unknown';

                      return DropdownMenuItem<int?>(
                        value: index,
                        child: Text(
                          name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                  ],
                  onChanged: (index) {
                    print('🎯 Department selected: index=$index');

                    // Immediately update the UI
                    setState(() {
                      _selectedDepartmentIndex = index;

                      // Also update the department ID immediately
                      if (index != null && index < _uniqueDepartments.length) {
                        final selectedDept = _uniqueDepartments[index];
                        final id = int.tryParse(
                            selectedDept['department__id']?.toString() ?? '0');
                        _selectedDepartmentId = id == 0 ? null : id;
                        print(
                            '🔍 Set department ID to: $_selectedDepartmentId');
                      } else {
                        _selectedDepartmentId = null;
                        print('🔍 Cleared department ID');
                      }
                    });

                    // Load students with the new filter
                    _loadStudents(
                        updateDepartmentId: false); // Don't update ID again
                  },
                  isExpanded: true,
                ),
              ),
              const SizedBox(width: 12),

              // Level Filter - FIXED: Using value directly
              Expanded(
                child: DropdownButtonFormField<String?>(
                  value: _selectedLevel,
                  decoration: InputDecoration(
                    labelText: 'Level',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: isDark ? Colors.grey[800] : Colors.white,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All Levels'),
                    ),
                    ..._levels.map((level) {
                      final levelStr = level['level']?.toString() ?? '';
                      if (levelStr.isEmpty)
                        return const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Unknown'),
                        );

                      return DropdownMenuItem<String?>(
                        value: levelStr,
                        child: Text('Level $levelStr'),
                      );
                    }).toList(),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedLevel = value;
                    });
                    _loadStudents();
                  },
                  isExpanded: true,
                ),
              ),

              // Clear Filters Button
              if (_selectedDepartmentIndex != null ||
                  _selectedLevel != null ||
                  _searchQuery.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear_all),
                  onPressed: _clearFilters,
                  tooltip: 'Clear all filters',
                ),
            ],
          ),

          // Results Info
          if (!_isLoading && !_isSearching)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline,
                      size: 16, color: AppColors.primaryBlue),
                  const SizedBox(width: 8),
                  Text(
                    'Showing $_totalStudents student${_totalStudents == 1 ? '' : 's'} from $_facultyName',
                    style: TextStyle(
                      color: AppColors.primaryBlue,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContentScreen() {
    return Scaffold(
      appBar: AppBar(
        title: Text('Students - $_facultyName'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStudents,
            tooltip: 'Refresh',
          ),
          if (_students.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.download),
              onPressed: () {
                _showExportOptions();
              },
              tooltip: 'Export Data',
            ),
        ],
      ),
      body: Column(
        children: [
          _buildFiltersSection(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : LayoutBuilder(
                    builder: (context, constraints) {
                      return RefreshIndicator(
                        onRefresh: _loadStudents,
                        child: SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minWidth: constraints.maxWidth,
                              minHeight: constraints.maxHeight,
                            ),
                            child: Container(
                              width: double.infinity,
                              margin: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child:
                                  _buildResponsiveTable(constraints.maxWidth),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildResponsiveTable(double maxWidth) {
    final isWideScreen = maxWidth > 1024;
    final columnSpacing = isWideScreen ? 40.0 : 20.0;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: maxWidth * 0.95,
        ),
        child: DataTable(
          columnSpacing: columnSpacing,
          horizontalMargin: 20,
          headingRowHeight: 50,
          dataRowMinHeight: 40,
          dataRowMaxHeight: 60,
          headingRowColor: MaterialStateProperty.all(Colors.grey.shade100),
          columns: [
            DataColumn(
              label: SizedBox(
                width: isWideScreen ? 120 : 100,
                child: const Text(
                  'Matricule',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            DataColumn(
              label: SizedBox(
                width: isWideScreen ? 200 : 150,
                child: const Text(
                  'Name',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            DataColumn(
              label: SizedBox(
                width: isWideScreen ? 180 : 140,
                child: const Text(
                  'Department',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            DataColumn(
              label: SizedBox(
                width: 80,
                child: const Text(
                  'Level',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            DataColumn(
              label: SizedBox(
                width: isWideScreen ? 250 : 180,
                child: const Text(
                  'Email',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            DataColumn(
              label: SizedBox(
                width: 120,
                child: const Text(
                  'Phone',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
          rows: _students.map((student) {
            final matricule = student['matricule']?.toString() ?? 'N/A';
            final firstName = student['first_name']?.toString() ?? '';
            final lastName = student['last_name']?.toString() ?? '';
            final fullName = '$firstName $lastName'.trim();
            final department = student['department_name']?.toString() ?? 'N/A';
            final level = student['level']?.toString() ?? 'N/A';
            final email = student['email']?.toString() ?? '';
            final phone = student['phone']?.toString() ?? '';

            return DataRow(
              cells: [
                DataCell(
                  SizedBox(
                    width: isWideScreen ? 120 : 100,
                    child: Tooltip(
                      message: matricule,
                      child: Text(
                        matricule,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                DataCell(
                  SizedBox(
                    width: isWideScreen ? 200 : 150,
                    child: Tooltip(
                      message: fullName,
                      child: Text(
                        fullName,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                DataCell(
                  SizedBox(
                    width: isWideScreen ? 180 : 140,
                    child: Tooltip(
                      message: department,
                      child: Text(
                        department,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                DataCell(
                  SizedBox(
                    width: 80,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getLevelColor(level),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          level,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                DataCell(
                  SizedBox(
                    width: isWideScreen ? 250 : 180,
                    child: email.isNotEmpty
                        ? Tooltip(
                            message: email,
                            child: Text(
                              email,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                        : const Text(
                            'N/A',
                            style: TextStyle(
                                color: Colors.grey,
                                fontStyle: FontStyle.italic),
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                ),
                DataCell(
                  SizedBox(
                    width: 120,
                    child: phone.isNotEmpty
                        ? Text(
                            phone,
                            overflow: TextOverflow.ellipsis,
                          )
                        : const Text(
                            'N/A',
                            style: TextStyle(
                                color: Colors.grey,
                                fontStyle: FontStyle.italic),
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                ),
              ],
              onSelectChanged: (_) {
                _showStudentDetails(student);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Color _getLevelColor(String level) {
    switch (level) {
      case '100':
        return Colors.blue.shade700;
      case '200':
        return Colors.green.shade700;
      case '300':
        return Colors.orange.shade700;
      case '400':
        return Colors.purple.shade700;
      case '500':
        return Colors.red.shade700;
      default:
        return Colors.grey.shade700;
    }
  }

  void _showStudentDetails(Map<String, dynamic> student) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('${student['first_name']} ${student['last_name']}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailRow('Matricule', student['matricule']?.toString()),
                _buildDetailRow(
                    'Name', '${student['first_name']} ${student['last_name']}'),
                _buildDetailRow(
                    'Department', student['department_name']?.toString()),
                _buildDetailRow('Level', student['level']?.toString()),
                _buildDetailRow('Email', student['email']?.toString()),
                _buildDetailRow('Phone', student['phone']?.toString()),
                if (student['gender'] != null)
                  _buildDetailRow('Gender', student['gender']?.toString()),
                if (student['address'] != null)
                  _buildDetailRow('Address', student['address']?.toString()),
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
  }

  Widget _buildDetailRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(value ?? 'Not available'),
          ),
        ],
      ),
    );
  }

  void _showExportOptions() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Export Students Data'),
          content: const Text('Export the current student list as:'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _exportAsCSV();
              },
              child: const Text('CSV File'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _exportAsPDF();
              },
              child: const Text('PDF Report'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  void _exportAsCSV() {
    // TODO: Implement CSV export
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('CSV export will be implemented soon'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _exportAsPDF() {
    // TODO: Implement PDF export
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('PDF export will be implemented soon'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _searchQuery.isEmpty) {
      return _buildLoadingScreen();
    }

    if (_error.isNotEmpty) {
      return _buildErrorScreen();
    }

    if (_students.isEmpty && !_isLoading) {
      return _buildEmptyScreen();
    }

    return _buildContentScreen();
  }
}
