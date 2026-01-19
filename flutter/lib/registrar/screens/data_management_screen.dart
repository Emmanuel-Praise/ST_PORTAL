// lib/registrar/screens/data_management_screen.dart - COMPLETE CORRECTED VERSION
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:catuc/registrar/screens/data_management/data_management_view.dart';
import 'package:catuc/registrar/screens/data_management/data_management_form.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/registrar/models/student.dart';
import 'package:catuc/registrar/models/teacher.dart';
import 'package:catuc/registrar/models/dean.dart';
import 'package:catuc/services/api_service.dart';

class DataManagementScreen extends StatefulWidget {
  final int currentScreenIndex;
  final Function(int) onScreenChange;

  const DataManagementScreen({
    super.key,
    required this.currentScreenIndex,
    required this.onScreenChange,
  });

  @override
  State<DataManagementScreen> createState() => _DataManagementScreenState();
}

class _DataManagementScreenState extends State<DataManagementScreen> {
  String _selectedTab = 'add';
  String _selectedCategory = 'student';

  List<Student> _students = [];
  List<Teacher> _teachers = [];
  List<Dean> _deans = [];

  // Filtered data for display
  List<Student> _filteredStudents = [];
  List<Teacher> _filteredTeachers = [];
  List<Dean> _filteredDeans = [];

  bool _isLoading = false;
  bool _loadingFaculties = false;
  bool _loadingDepartments = false;
  bool _initialLoadComplete = false;
  bool _showFilters = false;

  // Form controllers
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _levelController = TextEditingController();
  final TextEditingController _officeController = TextEditingController();

  // Faculty and Department dropdown data
  List<Map<String, dynamic>> _faculties = [];
  List<Map<String, dynamic>> _departments = [];
  List<Map<String, dynamic>> _filteredDepartments = [];

  // Selected dropdown values
  String? _selectedFacultyId;
  String? _selectedDepartmentId;
  String? _selectedFacultyName;
  String? _selectedDepartmentName;

  // For group editing - only for students
  final List<bool> _selectedItems = [];
  bool _selectAll = false;

  // Available levels for dropdown
  final List<String> _availableLevels = ['100', '200', '300', '400', '500'];

  // Group edit dialog variables
  String? _selectedFromLevel;
  String? _selectedToLevel;

  // Responsive variables
  final double _mobileBreakpoint = 768;

  // Filter variables
  String? _filterFacultyId;
  String? _filterDepartmentId;
  String? _filterLevel;

  // For department filter - filtered by selected faculty
  List<Map<String, dynamic>> _filterDepartmentsForFilter = [];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  // Load all initial data
  Future<void> _loadInitialData() async {
    try {
      await _loadFaculties();
      await _loadDepartments();
      await Future.wait([_loadStudents(), _loadTeachers(), _loadDeans()]);

      setState(() {
        _initialLoadComplete = true;
      });
    } catch (e) {
      print('Error loading initial data: $e');
    }
  }

  // Load students
  Future<void> _loadStudents() async {
    try {
      final students = await ApiService.getStudents();
      setState(() {
        _students = students;
        _filteredStudents = List.from(students);
      });
    } catch (e) {
      print('Error loading students: $e');
    }
  }

  // Load teachers
  Future<void> _loadTeachers() async {
    try {
      final teachers = await ApiService.getTeachers();
      setState(() {
        _teachers = teachers;
        _filteredTeachers = List.from(teachers);
      });
    } catch (e) {
      print('Error loading teachers: $e');
    }
  }

  // Load deans
  Future<void> _loadDeans() async {
    try {
      final deans = await ApiService.getDeans();
      setState(() {
        _deans = deans;
        _filteredDeans = List.from(deans);
      });
    } catch (e) {
      print('Error loading deans: $e');
    }
  }

  Future<void> _loadFaculties() async {
    setState(() {
      _loadingFaculties = true;
    });

    try {
      final faculties = await ApiService.getFaculties();
      setState(() {
        _faculties = faculties;
        _loadingFaculties = false;
      });
      print('✅ Loaded ${_faculties.length} faculties');
    } catch (e) {
      print('Failed to load faculties: $e');
      setState(() {
        _loadingFaculties = false;
      });
    }
  }

  // Load departments from API
  Future<void> _loadDepartments() async {
    setState(() {
      _loadingDepartments = true;
    });

    try {
      final departments = await ApiService.getDepartments();
      print('✅ Loaded ${departments.length} departments');

      // DEBUG: Print department structure
      if (departments.isNotEmpty) {
        print('📊 Department structure sample:');
        final firstDept = departments.first;
        print('  Keys: ${firstDept.keys}');
        print('  Values: $firstDept');
        print('  faculty_id field: ${firstDept['faculty_id']}');
        print('  faculty field: ${firstDept['faculty']}');
        print('  Type of faculty field: ${firstDept['faculty']?.runtimeType}');
      }

      setState(() {
        _departments = departments;
        _loadingDepartments = false;
      });

      print('🔍 If we have a selected faculty, filter departments');
      if (_selectedFacultyId != null) {
        print('🎯 Filtering for selected faculty ID: $_selectedFacultyId');
        _filterDepartmentsByFaculty(_selectedFacultyId!);
      } else {
        print(
            'ℹ️ No faculty selected yet, departments loaded but not filtered');
      }
    } catch (e) {
      print('Failed to load departments: $e');
      setState(() {
        _loadingDepartments = false;
      });
    }
  }

// Filter departments based on selected faculty - RESTORED WORKING VERSION
  void _filterDepartmentsByFaculty(String? facultyId) {
    print('🔍 Filtering departments for faculty ID: $facultyId');
    print('📊 Total departments: ${_departments.length}');
    print('📊 Total faculties: ${_faculties.length}');

    // Find faculty name for debugging
    if (facultyId != null) {
      final faculty = _faculties.firstWhere(
        (f) => f['id'].toString() == facultyId,
        orElse: () => {'name': 'Unknown Faculty', 'id': facultyId},
      );
      print('🏛️ Selected faculty: ${faculty['name']} (ID: $facultyId)');
    }

    setState(() {
      _selectedFacultyId = facultyId;

      if (facultyId != null && facultyId.isNotEmpty) {
        // Find faculty name
        final faculty = _faculties.firstWhere(
          (f) => f['id'].toString() == facultyId,
          orElse: () => {'name': 'Unknown Faculty', 'id': facultyId},
        );
        _selectedFacultyName = faculty['name'];

        // DEBUG: Print all departments
        if (_departments.isNotEmpty) {
          print('📝 All department data:');
          for (int i = 0; i < _departments.length; i++) {
            final dept = _departments[i];
            print('  Department ${i + 1}:');
            print('    ID: ${dept['id']}');
            print('    Name: ${dept['name']}');
            print('    Faculty field: ${dept['faculty']}');
            print('    Faculty ID: ${dept['faculty_id']}');
            print('    Full data: $dept');
          }
        }

        // Check for BOTH faculty and faculty_id fields
        _filteredDepartments = _departments.where((dept) {
          // Try faculty_id field first (string)
          final deptFacultyId = dept['faculty_id']?.toString();

          // If faculty_id is null, try faculty field (might be object or ID)
          if (deptFacultyId == null || deptFacultyId.isEmpty) {
            final facultyField = dept['faculty'];
            if (facultyField is Map) {
              // Faculty is an object, extract ID
              return facultyField['id']?.toString() == facultyId;
            } else if (facultyField is String) {
              // Faculty is a string ID
              return facultyField == facultyId;
            } else if (facultyField is int) {
              // Faculty is an int ID
              return facultyField.toString() == facultyId;
            }
            return false;
          }

          return deptFacultyId == facultyId;
        }).toList();

        print(
            '🎯 Found ${_filteredDepartments.length} departments for faculty $facultyId');

        // Reset department selection if no departments found
        if (_filteredDepartments.isEmpty) {
          print('⚠️ No departments available');
          _selectedDepartmentId = null;
          _selectedDepartmentName = null;
        } else if (_selectedDepartmentId != null) {
          final isValid = _filteredDepartments.any(
            (dept) => dept['id'].toString() == _selectedDepartmentId,
          );
          if (!isValid) {
            print('⚠️ Current department selection is invalid');
            _selectedDepartmentId = null;
            _selectedDepartmentName = null;
          }
        }
      } else {
        print('❌ No faculty selected');
        _selectedFacultyName = null;
        _filteredDepartments = [];
        _selectedDepartmentId = null;
        _selectedDepartmentName = null;
      }
    });
  }

  // Apply filters
  void _applyFilters() {
    setState(() {
      if (_selectedCategory == 'student') {
        if (_filterFacultyId == null &&
            _filterDepartmentId == null &&
            _filterLevel == null) {
          _filteredStudents = List.from(_students);
        } else {
          _filteredStudents = _students.where((student) {
            bool matches = true;

            // Faculty filter
            if (_filterFacultyId != null && _filterFacultyId!.isNotEmpty) {
              matches = matches &&
                  student.faculty == _getFacultyNameById(_filterFacultyId!);
            }

            // Department filter
            if (_filterDepartmentId != null &&
                _filterDepartmentId!.isNotEmpty) {
              matches = matches &&
                  student.department ==
                      _getDepartmentNameById(_filterDepartmentId!);
            }

            // Level filter
            if (_filterLevel != null && _filterLevel!.isNotEmpty) {
              matches = matches && (student.level == _filterLevel);
            }

            return matches;
          }).toList();
        }
      } else if (_selectedCategory == 'teacher') {
        if (_filterFacultyId == null && _filterDepartmentId == null) {
          _filteredTeachers = List.from(_teachers);
        } else {
          _filteredTeachers = _teachers.where((teacher) {
            bool matches = true;

            if (_filterFacultyId != null && _filterFacultyId!.isNotEmpty) {
              matches = matches &&
                  teacher.faculty == _getFacultyNameById(_filterFacultyId!);
            }

            if (_filterDepartmentId != null &&
                _filterDepartmentId!.isNotEmpty) {
              matches = matches &&
                  teacher.department ==
                      _getDepartmentNameById(_filterDepartmentId!);
            }

            return matches;
          }).toList();
        }
      } else if (_selectedCategory == 'dean') {
        if (_filterFacultyId == null) {
          _filteredDeans = List.from(_deans);
        } else {
          _filteredDeans = _deans.where((dean) {
            return dean.faculty == _getFacultyNameById(_filterFacultyId!);
          }).toList();
        }
      }

      _updateSelectedItems();
    });
  }

  // Clear filters
  void _clearFilters() {
    setState(() {
      _filterFacultyId = null;
      _filterDepartmentId = null;
      _filterLevel = null;
      _filterDepartmentsForFilter = [];

      _filteredStudents = List.from(_students);
      _filteredTeachers = List.from(_teachers);
      _filteredDeans = List.from(_deans);

      _updateSelectedItems();
    });
  }

  // Get faculty name by ID
  String _getFacultyNameById(String id) {
    if (_faculties.isEmpty) {
      return 'Faculty ID: $id';
    }

    try {
      final faculty = _faculties.firstWhere(
        (f) => f['id'].toString() == id,
        orElse: () => {'name': 'Unknown Faculty'},
      );

      return faculty['name']?.toString() ?? 'Unknown Faculty';
    } catch (e) {
      return 'Faculty ID: $id';
    }
  }

  // Get department name by ID
  String _getDepartmentNameById(String id) {
    if (_departments.isEmpty) return '';

    final department = _departments.firstWhere(
      (d) => d['id'].toString() == id,
      orElse: () => {'name': ''},
    );

    return department['name']?.toString() ?? '';
  }

  // Handle faculty selection for filters
  void _onFilterFacultySelected(String? facultyId) {
    print('🔍 Filter faculty selected: $facultyId');
    print('📊 Total departments: ${_departments.length}');

    setState(() {
      _filterFacultyId = facultyId;
      _filterDepartmentId = null;

      if (facultyId != null) {
        // Check for BOTH faculty and faculty_id fields in departments
        _filterDepartmentsForFilter = _departments.where((dept) {
          // Try faculty_id field first (string)
          final deptFacultyId = dept['faculty_id']?.toString();

          // If faculty_id is null, try faculty field (might be object or ID)
          if (deptFacultyId == null || deptFacultyId.isEmpty) {
            final facultyField = dept['faculty'];
            if (facultyField is Map) {
              // Faculty is an object, extract ID
              return facultyField['id']?.toString() == facultyId;
            } else if (facultyField is String) {
              // Faculty is a string ID
              return facultyField == facultyId;
            } else if (facultyField is int) {
              // Faculty is an int ID
              return facultyField.toString() == facultyId;
            }
            return false;
          }

          return deptFacultyId == facultyId;
        }).toList();

        print(
            '🎯 Showing ${_filterDepartmentsForFilter.length} departments for filter');
      } else {
        _filterDepartmentsForFilter = [];
      }
    });
    _applyFilters();
  }

  // Handle department selection for filters
  void _onFilterDepartmentSelected(String? departmentId) {
    setState(() {
      _filterDepartmentId = departmentId;
    });
    _applyFilters();
  }

  // Handle level selection for filters
  void _onFilterLevelSelected(String? level) {
    setState(() {
      _filterLevel = level;
    });
    _applyFilters();
  }

  // Handle department selection for form
  void _onDepartmentSelected(String? departmentId) {
    if (departmentId == null) return;

    setState(() {
      _selectedDepartmentId = departmentId;

      final department = _filteredDepartments.firstWhere(
        (dept) => dept['id'].toString() == departmentId,
        orElse: () => {'name': 'Unknown Department'},
      );
      _selectedDepartmentName = department['name'];
    });
  }

  // Get full name from first and last name
  String get _fullName {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();

    if (firstName.isNotEmpty && lastName.isNotEmpty) {
      return '$firstName $lastName';
    } else if (firstName.isNotEmpty) {
      return firstName;
    } else if (lastName.isNotEmpty) {
      return lastName;
    }
    return '';
  }

  Future<void> _loadData() async {
    if (_selectedTab != 'view') return;

    setState(() {
      _isLoading = true;
    });

    try {
      if (_selectedCategory == 'student') {
        await _loadStudents();
      } else if (_selectedCategory == 'teacher') {
        await _loadTeachers();
      } else if (_selectedCategory == 'dean') {
        await _loadDeans();
      }

      _applyFilters();
    } catch (e) {
      _showSnackBar('Failed to load data: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<dynamic> _getCurrentData() {
    switch (_selectedCategory) {
      case 'student':
        return _filteredStudents;
      case 'teacher':
        return _filteredTeachers;
      case 'dean':
        return _filteredDeans;
      default:
        return [];
    }
  }

  List<dynamic> _getAllData() {
    switch (_selectedCategory) {
      case 'student':
        return _students;
      case 'teacher':
        return _teachers;
      case 'dean':
        return _deans;
      default:
        return [];
    }
  }

  void _updateSelectedItems() {
    final data = _getCurrentData();
    _selectedItems.clear();
    _selectedItems.addAll(List<bool>.filled(data.length, false));
    _selectAll = false;
  }

  void _addData() async {
    // Validation
    if (_firstNameController.text.isEmpty && _lastNameController.text.isEmpty) {
      _showSnackBar('Please enter at least first name or last name');
      return;
    }

    if (_selectedFacultyId == null) {
      _showSnackBar('Please select a faculty');
      return;
    }

    if (_selectedCategory != 'dean' && _selectedDepartmentId == null) {
      _showSnackBar('Please select a department');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      if (_selectedCategory == 'student') {
        Student newStudent = Student(
          id: 0,
          matricule: _idController.text.isNotEmpty
              ? _idController.text
              : 'CATUC${DateTime.now().year}${_students.length + 1}',
          fullName: _fullName,
          email: _emailController.text,
          phone: _phoneController.text,
          faculty: _selectedFacultyName ?? '',
          department: _selectedDepartmentName ?? '',
          level:
              _levelController.text.isNotEmpty ? _levelController.text : '100',
        );

        await ApiService.createStudent(newStudent);
        _showSnackBar('Student added successfully!');
      } else if (_selectedCategory == 'teacher') {
        Teacher newTeacher = Teacher(
          id: 0,
          teacherId: _idController.text.isNotEmpty
              ? _idController.text
              : 'TE-${1000 + _teachers.length + 1}',
          fullName: _fullName,
          email: _emailController.text,
          phone: _phoneController.text,
          faculty: _selectedFacultyName ?? '',
          department: _selectedDepartmentName ?? '',
          courses: [],
        );

        await ApiService.createTeacher(newTeacher);
        _showSnackBar('Teacher added successfully!');
      } else if (_selectedCategory == 'dean') {
        // IMPORTANT: Get faculty ID from selection, not name
        int facultyId = 0;
        String facultyName = '';

        if (_selectedFacultyId != null) {
          facultyId = int.tryParse(_selectedFacultyId!) ?? 0;
          facultyName = _selectedFacultyName ?? '';
        }

        Dean newDean = Dean(
          id: 0,
          deanId: _idController.text.isNotEmpty
              ? _idController.text
              : 'DE-${2000 + _deans.length + 1}',
          fullName: _fullName,
          email: _emailController.text,
          phone: _phoneController.text,
          faculty: facultyName, // For display
          facultyId: facultyId, // For API
        );

        await ApiService.createDean(newDean);
        _showSnackBar('Dean added successfully!');
      }

      // Reload the specific data
      if (_selectedCategory == 'student') {
        await _loadStudents();
      } else if (_selectedCategory == 'teacher') {
        await _loadTeachers();
      } else if (_selectedCategory == 'dean') {
        await _loadDeans();
      }

      _clearForm();
    } catch (e) {
      _showSnackBar('Failed to add: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _editData(int index) {
    final data = _getCurrentData();
    if (index >= data.length) return;

    // Store original data
    final originalItem = data[index];

    // Create separate controllers for the edit dialog
    final editFirstNameController = TextEditingController();
    final editLastNameController = TextEditingController();
    final editIdController = TextEditingController();
    final editEmailController = TextEditingController();
    final editPhoneController = TextEditingController();
    final editLevelController = TextEditingController();
    final editOfficeController = TextEditingController();

    // Variables for dropdowns
    String? editSelectedFacultyId;
    String? editSelectedDepartmentId;
    String? editSelectedFacultyName;
    String? editSelectedDepartmentName;
    List<Map<String, dynamic>> editFilteredDepartments = [];

    // Parse full name into first and last name
    String fullName = '';

    if (_selectedCategory == 'student') {
      Student student = data[index] as Student;
      fullName = student.fullName;
      editEmailController.text = student.email;
      editPhoneController.text = student.phone;
      editIdController.text = student.matricule;
      editLevelController.text = student.level;

      // Store faculty and department names
      editSelectedFacultyName = student.faculty;
      editSelectedDepartmentName = student.department;

      // Find faculty ID from name
      for (var faculty in _faculties) {
        if (faculty['name'] == student.faculty && faculty['id'] != null) {
          editSelectedFacultyId = faculty['id'].toString();
          break;
        }
      }

      // Filter departments based on faculty
      if (editSelectedFacultyId != null) {
        editFilteredDepartments = _departments.where((dept) {
          final deptFacultyId = dept['faculty_id']?.toString();
          return deptFacultyId == editSelectedFacultyId;
        }).toList();

        // Find department ID
        for (var dept in editFilteredDepartments) {
          if (dept['name'] == student.department && dept['id'] != null) {
            editSelectedDepartmentId = dept['id'].toString();
            break;
          }
        }
      }
    } else if (_selectedCategory == 'teacher') {
      Teacher teacher = data[index] as Teacher;
      fullName = teacher.fullName;
      editEmailController.text = teacher.email;
      editPhoneController.text = teacher.phone;
      editIdController.text = teacher.teacherId;

      editSelectedFacultyName = teacher.faculty;
      editSelectedDepartmentName = teacher.department;

      // Find faculty ID from name
      for (var faculty in _faculties) {
        if (faculty['name'] == teacher.faculty && faculty['id'] != null) {
          editSelectedFacultyId = faculty['id'].toString();
          break;
        }
      }

      // Filter departments based on faculty
      if (editSelectedFacultyId != null) {
        editFilteredDepartments = _departments.where((dept) {
          final deptFacultyId = dept['faculty_id']?.toString();
          return deptFacultyId == editSelectedFacultyId;
        }).toList();

        // Find department ID
        for (var dept in editFilteredDepartments) {
          if (dept['name'] == teacher.department && dept['id'] != null) {
            editSelectedDepartmentId = dept['id'].toString();
            break;
          }
        }
      }
    } else if (_selectedCategory == 'dean') {
      Dean dean = data[index] as Dean;
      fullName = dean.fullName;
      editEmailController.text = dean.email;
      editPhoneController.text = dean.phone;
      editIdController.text = dean.deanId;

      // Store faculty ID and name
      editSelectedFacultyName = dean.faculty;
      editSelectedFacultyId = dean.facultyId.toString(); // Use the facultyId

      // Find faculty from faculties list
      for (var faculty in _faculties) {
        if (faculty['id'] == dean.facultyId) {
          editSelectedFacultyName = faculty['name'];
          editSelectedFacultyId = faculty['id'].toString();
          break;
        }
      }
    }

    // Split full name into first and last name
    if (fullName.isNotEmpty) {
      final nameParts = fullName.split(' ');
      if (nameParts.length >= 2) {
        editFirstNameController.text = nameParts.first;
        editLastNameController.text = nameParts.sublist(1).join(' ');
      } else {
        editFirstNameController.text = fullName;
        editLastNameController.text = '';
      }
    }

    // Store the index for updating later
    final editIndex = index;

    // Show edit dialog
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              insetPadding: EdgeInsets.symmetric(
                horizontal: MediaQuery.of(context).size.width < 600 ? 16 : 100,
                vertical: 20,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 500,
                  maxHeight: MediaQuery.of(context).size.height * 0.85,
                ),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Edit ${_selectedCategory.capitalize()}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.close, size: 20),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                        SizedBox(height: 16),

                        // Responsive layout
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isSmallScreen = constraints.maxWidth < 400;

                            return Column(
                              children: [
                                // First and Last Name - Stack vertically on small screens
                                if (isSmallScreen)
                                  Column(
                                    children: [
                                      TextField(
                                        controller: editFirstNameController,
                                        decoration: InputDecoration(
                                          labelText: 'First Name',
                                          border: OutlineInputBorder(),
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                        ),
                                      ),
                                      SizedBox(height: 12),
                                      TextField(
                                        controller: editLastNameController,
                                        decoration: InputDecoration(
                                          labelText: 'Last Name',
                                          border: OutlineInputBorder(),
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                else
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: editFirstNameController,
                                          decoration: InputDecoration(
                                            labelText: 'First Name',
                                            border: OutlineInputBorder(),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 12,
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 12),
                                      Expanded(
                                        child: TextField(
                                          controller: editLastNameController,
                                          decoration: InputDecoration(
                                            labelText: 'Last Name',
                                            border: OutlineInputBorder(),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 12,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                SizedBox(height: 16),

                                // ID Field
                                TextField(
                                  controller: editIdController,
                                  decoration: InputDecoration(
                                    labelText: _selectedCategory == 'student'
                                        ? 'Matricule'
                                        : _selectedCategory == 'teacher'
                                            ? 'Teacher ID'
                                            : 'Dean ID',
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 16),

                                // Email
                                TextField(
                                  controller: editEmailController,
                                  decoration: InputDecoration(
                                    labelText: 'Email',
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 16),

                                // Phone
                                TextField(
                                  controller: editPhoneController,
                                  decoration: InputDecoration(
                                    labelText: 'Phone',
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 16),
                              ],
                            );
                          },
                        ),

                        // Faculty Dropdown
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Faculty *',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey[700],
                              ),
                            ),
                            SizedBox(height: 4),
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.grey.shade400),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: editSelectedFacultyId,
                                  isExpanded: true,
                                  hint: Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 12),
                                    child: Text('Select Faculty'),
                                  ),
                                  items: [
                                    DropdownMenuItem<String>(
                                      value: null,
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        child: Text(
                                          'Select Faculty',
                                          style: TextStyle(color: Colors.grey),
                                        ),
                                      ),
                                    ),
                                    ..._faculties.map((faculty) {
                                      return DropdownMenuItem<String>(
                                        value: faculty['id']?.toString(),
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                          child: Text(
                                            faculty['name'] ??
                                                'Unknown Faculty',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      );
                                    }),
                                  ],
                                  onChanged: (value) {
                                    setState(() {
                                      editSelectedFacultyId = value;
                                      if (value != null) {
                                        // Find faculty name
                                        for (var faculty in _faculties) {
                                          if (faculty['id'].toString() ==
                                              value) {
                                            editSelectedFacultyName =
                                                faculty['name'];
                                            break;
                                          }
                                        }

                                        // Filter departments for this faculty
                                        editFilteredDepartments =
                                            _departments.where((dept) {
                                          final deptFacultyId =
                                              dept['faculty_id']?.toString();
                                          return deptFacultyId == value;
                                        }).toList();

                                        // Reset department selection
                                        editSelectedDepartmentId = null;
                                        editSelectedDepartmentName = null;
                                      } else {
                                        editSelectedFacultyName = null;
                                        editFilteredDepartments = [];
                                        editSelectedDepartmentId = null;
                                        editSelectedDepartmentName = null;
                                      }
                                    });
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Department Dropdown (for students and teachers only)
                        if (_selectedCategory != 'dean') ...[
                          SizedBox(height: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Department *',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey[700],
                                ),
                              ),
                              SizedBox(height: 4),
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  border:
                                      Border.all(color: Colors.grey.shade400),
                                ),
                                child: editSelectedFacultyId == null
                                    ? Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 16,
                                        ),
                                        child: Text(
                                          'Select a faculty first',
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      )
                                    : DropdownButtonHideUnderline(
                                        child: DropdownButton<String>(
                                          value: editSelectedDepartmentId,
                                          isExpanded: true,
                                          hint: Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 12,
                                            ),
                                            child: Text(
                                              editFilteredDepartments.isEmpty
                                                  ? 'No departments available'
                                                  : 'Select Department',
                                            ),
                                          ),
                                          items: [
                                            DropdownMenuItem<String>(
                                              value: null,
                                              child: Padding(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                ),
                                                child: Text(
                                                  'Select Department',
                                                  style: TextStyle(
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            ...editFilteredDepartments
                                                .map((dept) {
                                              return DropdownMenuItem<String>(
                                                value: dept['id']?.toString(),
                                                child: Padding(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                  ),
                                                  child: Text(
                                                    dept['name'] ??
                                                        'Unknown Department',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              );
                                            }),
                                          ],
                                          onChanged:
                                              editFilteredDepartments.isEmpty
                                                  ? null
                                                  : (value) {
                                                      setState(() {
                                                        editSelectedDepartmentId =
                                                            value;
                                                        if (value != null) {
                                                          for (var dept
                                                              in editFilteredDepartments) {
                                                            if (dept['id']
                                                                    .toString() ==
                                                                value) {
                                                              editSelectedDepartmentName =
                                                                  dept['name'];
                                                              break;
                                                            }
                                                          }
                                                        } else {
                                                          editSelectedDepartmentName =
                                                              null;
                                                        }
                                                      });
                                                    },
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ],

                        // Level (for students only)
                        if (_selectedCategory == 'student') ...[
                          SizedBox(height: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Level *',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey[700],
                                ),
                              ),
                              SizedBox(height: 4),
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  border:
                                      Border.all(color: Colors.grey.shade400),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: editLevelController.text.isNotEmpty
                                        ? editLevelController.text
                                        : null,
                                    isExpanded: true,
                                    hint: Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 12),
                                      child: Text('Select Level'),
                                    ),
                                    items: [
                                      DropdownMenuItem<String>(
                                        value: null,
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                          child: Text(
                                            'Select Level',
                                            style:
                                                TextStyle(color: Colors.grey),
                                          ),
                                        ),
                                      ),
                                      ..._availableLevels.map((level) {
                                        return DropdownMenuItem<String>(
                                          value: level,
                                          child: Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 12,
                                            ),
                                            child: Text('Level $level'),
                                          ),
                                        );
                                      }),
                                    ],
                                    onChanged: (value) {
                                      setState(() {
                                        editLevelController.text = value ?? '';
                                      });
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],

                        // Faculty as Office (for deans only)
                        if (_selectedCategory == 'dean') ...[
                          SizedBox(height: 16),
                          TextField(
                            controller: editOfficeController,
                            decoration: InputDecoration(
                              labelText: 'Faculty',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ],

                        SizedBox(height: 24),

                        // Buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                'Cancel',
                                style: TextStyle(color: Colors.grey[700]),
                              ),
                            ),
                            SizedBox(width: 12),
                            ElevatedButton(
                              onPressed: () async {
                                // Validate required fields
                                if (editFirstNameController.text.isEmpty &&
                                    editLastNameController.text.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Please enter at least first or last name',
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }

                                if (editSelectedFacultyName == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Please select a faculty'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }

                                if (_selectedCategory != 'dean' &&
                                    editSelectedDepartmentName == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content:
                                          Text('Please select a department'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }

                                if (_selectedCategory == 'student' &&
                                    editLevelController.text.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Please select a level'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }

                                try {
                                  // Show loading
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Row(
                                        children: [
                                          SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          ),
                                          SizedBox(width: 12),
                                          Text('Updating...'),
                                        ],
                                      ),
                                      duration: Duration(seconds: 2),
                                    ),
                                  );

                                  // Get full name
                                  String getEditFullName() {
                                    final firstName =
                                        editFirstNameController.text.trim();
                                    final lastName =
                                        editLastNameController.text.trim();

                                    if (firstName.isNotEmpty &&
                                        lastName.isNotEmpty) {
                                      return '$firstName $lastName';
                                    } else if (firstName.isNotEmpty) {
                                      return firstName;
                                    } else if (lastName.isNotEmpty) {
                                      return lastName;
                                    }
                                    return '';
                                  }

                                  if (_selectedCategory == 'student') {
                                    Student student =
                                        _filteredStudents[editIndex];
                                    Student updatedStudent = student.copyWith(
                                      matricule: editIdController.text,
                                      fullName: getEditFullName(),
                                      email: editEmailController.text,
                                      phone: editPhoneController.text,
                                      faculty: editSelectedFacultyName!,
                                      department: editSelectedDepartmentName!,
                                      level: editLevelController.text,
                                    );

                                    final result =
                                        await ApiService.updateStudent(
                                      updatedStudent,
                                    );

                                    // Update in both filtered and main lists
                                    int mainIndex = _students.indexWhere(
                                      (s) => s.id == result.id,
                                    );
                                    if (mainIndex != -1) {
                                      _students[mainIndex] = result;
                                    }
                                    _filteredStudents[editIndex] = result;
                                  } else if (_selectedCategory == 'teacher') {
                                    Teacher teacher =
                                        _filteredTeachers[editIndex];
                                    Teacher updatedTeacher = teacher.copyWith(
                                      teacherId: editIdController.text,
                                      fullName: getEditFullName(),
                                      email: editEmailController.text,
                                      phone: editPhoneController.text,
                                      faculty: editSelectedFacultyName!,
                                      department: editSelectedDepartmentName!,
                                    );

                                    final result =
                                        await ApiService.updateTeacher(
                                      updatedTeacher,
                                    );

                                    // Update in both filtered and main lists
                                    int mainIndex = _teachers.indexWhere(
                                      (t) => t.id == result.id,
                                    );
                                    if (mainIndex != -1) {
                                      _teachers[mainIndex] = result;
                                    }
                                    _filteredTeachers[editIndex] = result;
                                  } else if (_selectedCategory == 'dean') {
                                    Dean dean = _filteredDeans[editIndex];
                                    Dean updatedDean = dean.copyWith(
                                      deanId: editIdController.text,
                                      fullName: getEditFullName(),
                                      email: editEmailController.text,
                                      phone: editPhoneController.text,
                                      faculty: editSelectedFacultyName!,
                                    );

                                    final result = await ApiService.updateDean(
                                      updatedDean,
                                    );

                                    // Update in both filtered and main lists
                                    int mainIndex = _deans.indexWhere(
                                      (d) => d.id == result.id,
                                    );
                                    if (mainIndex != -1) {
                                      _deans[mainIndex] = result;
                                    }
                                    _filteredDeans[editIndex] = result;
                                  }

                                  // Update UI
                                  _updateSelectedItems();

                                  // Show success message
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '${_selectedCategory.capitalize()} updated successfully!',
                                      ),
                                      backgroundColor: Colors.green,
                                      duration: Duration(seconds: 2),
                                    ),
                                  );

                                  Navigator.pop(context);
                                  setState(() {}); // Force rebuild
                                } catch (e) {
                                  // Show error message
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Failed to update: $e'),
                                      backgroundColor: Colors.red,
                                      duration: Duration(seconds: 3),
                                    ),
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryBlue,
                                foregroundColor: Colors.white,
                              ),
                              child: Text('Save Changes'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _deleteData(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: Text(
          'Are you sure you want to delete this $_selectedCategory?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              _performDelete(index);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _performDelete(int index) async {
    try {
      setState(() {
        _isLoading = true;
      });

      if (_selectedCategory == 'student') {
        Student student = _filteredStudents[index];
        await ApiService.deleteStudent(student.id);
        _showSnackBar('Student deleted successfully!');

        // Remove from both lists
        _students.removeWhere((s) => s.id == student.id);
        _filteredStudents.removeAt(index);
      } else if (_selectedCategory == 'teacher') {
        Teacher teacher = _filteredTeachers[index];
        await ApiService.deleteTeacher(teacher.id);
        _showSnackBar('Teacher deleted successfully!');

        // Remove from both lists
        _teachers.removeWhere((t) => t.id == teacher.id);
        _filteredTeachers.removeAt(index);
      } else if (_selectedCategory == 'dean') {
        Dean dean = _filteredDeans[index];
        await ApiService.deleteDean(dean.id);
        _showSnackBar('Dean deleted successfully!');

        // Remove from both lists
        _deans.removeWhere((d) => d.id == dean.id);
        _filteredDeans.removeAt(index);
      }

      // Update UI
      _updateSelectedItems();
      setState(() {});
    } catch (e) {
      _showSnackBar('Failed to delete: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _toggleSelectAll(bool value) {
    setState(() {
      _selectAll = value;
      for (int i = 0; i < _selectedItems.length; i++) {
        _selectedItems[i] = value;
      }
    });
  }

  void _toggleItemSelection(int index, bool value) {
    setState(() {
      _selectedItems[index] = value;
      _selectAll = _selectedItems.every((item) => item);
    });
  }

  int _getSelectedCount() {
    return _selectedItems.where((item) => item).length;
  }

  List<int> _getSelectedIndices() {
    List<int> indices = [];
    for (int i = 0; i < _selectedItems.length; i++) {
      if (_selectedItems[i]) {
        indices.add(i);
      }
    }
    return indices;
  }

  void _applyLevelUpdate() async {
    if (_selectedFromLevel == null || _selectedToLevel == null) {
      _showSnackBar('Please select both "From Level" and "To Level"');
      return;
    }

    if (_selectedFromLevel == _selectedToLevel) {
      _showSnackBar('Please select different levels for update');
      return;
    }

    final selectedIndices = _getSelectedIndices();
    if (selectedIndices.isEmpty) {
      _showSnackBar('Please select at least one student to update');
      return;
    }

    List<int> studentIds = [];
    for (int index in selectedIndices) {
      if (index < _filteredStudents.length) {
        studentIds.add(_filteredStudents[index].id);
      }
    }

    try {
      await ApiService.bulkLevelUpdate(
        studentIds: studentIds,
        fromLevel: _selectedFromLevel!,
        toLevel: _selectedToLevel!,
      );

      _showSnackBar(
        'Updated students from Level $_selectedFromLevel to Level $_selectedToLevel',
      );
      _toggleSelectAll(false);

      await _loadStudents(); // Reload students
      _applyFilters(); // Reapply filters
    } catch (e) {
      _showSnackBar('Failed to update levels: $e');
    }
  }

  void _openGroupLevelEditDialog() {
    final selectedCount = _getSelectedCount();
    if (selectedCount == 0) {
      _showSnackBar('Please select at least one student to update');
      return;
    }

    _selectedFromLevel = null;
    _selectedToLevel = null;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.group, color: AppColors.primaryBlue),
                const SizedBox(width: 8),
                Text('Group Level Update ($selectedCount selected)'),
              ],
            ),
            content: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Update student levels in bulk. This will change all selected students from one level to another.',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 20),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'From Level',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedFromLevel,
                            isExpanded: true,
                            hint: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text('Select Current Level'),
                            ),
                            items: _availableLevels
                                .map(
                                  (level) => DropdownMenuItem<String>(
                                    value: level,
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: Text('Level $level'),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedFromLevel = value;
                              });
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Icon(
                      Icons.arrow_downward,
                      color: AppColors.primaryBlue,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'To Level',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedToLevel,
                            isExpanded: true,
                            hint: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text('Select New Level'),
                            ),
                            items: _availableLevels
                                .map(
                                  (level) => DropdownMenuItem<String>(
                                    value: level,
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: Text('Level $level'),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedToLevel = value;
                              });
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: Colors.blue.shade700,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'What will happen:',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'All selected students who are currently in Level $_selectedFromLevel ${_selectedFromLevel != null ? '' : '[select level]'} '
                          'will be updated to Level $_selectedToLevel ${_selectedToLevel != null ? '' : '[select level]'}.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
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
                onPressed: _applyLevelUpdate,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                ),
                child: const Text('Update Levels'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _clearForm() {
    _firstNameController.clear();
    _lastNameController.clear();
    _idController.clear();
    _emailController.clear();
    _phoneController.clear();
    _levelController.clear();
    _officeController.clear();

    setState(() {
      _selectedFacultyId = null;
      _selectedDepartmentId = null;
      _selectedFacultyName = null;
      _selectedDepartmentName = null;
      _filteredDepartments = [];
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.primaryBlue,
        duration: Duration(seconds: 3),
      ),
    );
  }

  // Build filter section
  Widget _buildFilterSection() {
    if (_selectedTab != 'view') return const SizedBox.shrink();
    if (!_showFilters) return const SizedBox.shrink();

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < _mobileBreakpoint;

    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.filter_list, size: 20, color: AppColors.primaryBlue),
              SizedBox(width: 8),
              Text(
                'Filters',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
              Spacer(),
              IconButton(
                icon: Icon(Icons.close, size: 18),
                onPressed: () {
                  setState(() {
                    _showFilters = false;
                  });
                },
                padding: EdgeInsets.zero,
                constraints: BoxConstraints(),
              ),
            ],
          ),
          SizedBox(height: 12),

          // Responsive filter layout
          if (isMobile)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _buildFilterFields(),
            )
          else
            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: _buildFilterFields(),
            ),

          SizedBox(height: 16),

          // Filter buttons
          Row(
            mainAxisAlignment:
                isMobile ? MainAxisAlignment.center : MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: _clearFilters,
                child: Text('Clear Filters'),
              ),
              SizedBox(width: 12),
              ElevatedButton(
                onPressed: _applyFilters,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                ),
                child: Text('Apply Filters'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper method to build filter fields
  List<Widget> _buildFilterFields() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < _mobileBreakpoint;

    return [
      // Faculty filter
      SizedBox(
        width: isMobile ? double.infinity : 200,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Faculty',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
            SizedBox(height: 4),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _filterFacultyId,
                  isExpanded: true,
                  hint: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('All Faculties'),
                  ),
                  items: [
                    DropdownMenuItem<String>(
                      value: null,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('All Faculties'),
                      ),
                    ),
                    ..._faculties.map((faculty) {
                      return DropdownMenuItem<String>(
                        value: faculty['id']?.toString(),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            faculty['name']?.toString() ?? 'Unknown',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      );
                    }),
                  ],
                  onChanged: (value) {
                    _onFilterFacultySelected(value);
                  },
                ),
              ),
            ),
          ],
        ),
      ),

      // Department filter (only for students and teachers)
      if (_selectedCategory == 'student' || _selectedCategory == 'teacher')
        SizedBox(
          width: isMobile ? double.infinity : 220,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Department',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[700],
                ),
              ),
              SizedBox(height: 4),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: _filterFacultyId == null || _filterFacultyId!.isEmpty
                    ? Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 16,
                        ),
                        child: Text(
                          'Select a faculty first',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      )
                    : _filterDepartmentsForFilter.isEmpty
                        ? Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 16,
                            ),
                            child: Text(
                              'No departments available',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          )
                        : DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _filterDepartmentId,
                              isExpanded: true,
                              hint: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Text('All Departments'),
                              ),
                              items: [
                                DropdownMenuItem<String>(
                                  value: null,
                                  child: Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 12),
                                    child: Text('All Departments'),
                                  ),
                                ),
                                ..._filterDepartmentsForFilter.map((dept) {
                                  return DropdownMenuItem<String>(
                                    value: dept['id']?.toString(),
                                    child: Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 12),
                                      child: Text(
                                        dept['name']?.toString() ??
                                            'Unknown Department',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  );
                                }),
                              ],
                              onChanged: (value) {
                                _onFilterDepartmentSelected(value);
                              },
                            ),
                          ),
              ),
            ],
          ),
        ),

      // Level filter (only for students)
      if (_selectedCategory == 'student')
        SizedBox(
          width: isMobile ? double.infinity : 150,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Level',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[700],
                ),
              ),
              SizedBox(height: 4),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _filterLevel,
                    isExpanded: true,
                    hint: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('All Levels'),
                    ),
                    items: [
                      DropdownMenuItem<String>(
                        value: null,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text('All Levels'),
                        ),
                      ),
                      ..._availableLevels.map((level) {
                        return DropdownMenuItem<String>(
                          value: level,
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text('Level $level'),
                          ),
                        );
                      }),
                    ],
                    onChanged: _onFilterLevelSelected,
                  ),
                ),
              ),
            ],
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < _mobileBreakpoint;

    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Header with back button
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: AppColors.primaryBlue),
                    onPressed: () => widget.onScreenChange(0),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Data Management',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ],
              ),
            ),

            // Category Switcher
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: _buildCategorySwitcher(),
            ),

            // Tabs (Add/View)
            Container(
              margin: EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildTabButton(
                      label: 'Add ${_selectedCategory.capitalize()}',
                      tab: 'add',
                      icon: Icons.add,
                    ),
                  ),
                  Expanded(
                    child: _buildTabButton(
                      label: 'View ${_selectedCategory.capitalize()}s',
                      tab: 'view',
                      icon: Icons.list,
                    ),
                  ),
                ],
              ),
            ),

            // Filter toggle button (only for view tab)
            if (_selectedTab == 'view')
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _showFilters = !_showFilters;
                      });
                    },
                    icon: Icon(
                      _showFilters ? Icons.filter_list_off : Icons.filter_list,
                      size: 16,
                    ),
                    label: Text(_showFilters ? 'Hide Filters' : 'Show Filters'),
                  ),
                ),
              ),

            // Filter section
            if (_selectedTab == 'view' && _showFilters)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: _buildFilterSection(),
              ),

            // Main content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: _buildMainContent(isMobile),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySwitcher() {
    return Container(
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.lightSurface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildCategoryButton(
            label: 'Student',
            icon: Icons.school_outlined,
            category: 'student',
            count: _students.length,
          ),
          SizedBox(width: 8),
          _buildCategoryButton(
            label: 'Teacher',
            icon: Icons.person_outlined,
            category: 'teacher',
            count: _teachers.length,
          ),
          SizedBox(width: 8),
          _buildCategoryButton(
            label: 'Dean',
            icon: Icons.badge_outlined,
            category: 'dean',
            count: _deans.length,
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryButton({
    required String label,
    required IconData icon,
    required String category,
    required int count,
  }) {
    bool isSelected = _selectedCategory == category;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedCategory = category;
            _clearForm();
            _clearFilters();
            _showFilters = false;
            if (_selectedTab == 'view') {
              _updateSelectedItems();
              _loadData();
            }
          });
        },
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryBlue : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppColors.primaryBlue : Colors.grey.shade300,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? Colors.white : AppColors.primaryBlue,
              ),
              SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : Colors.black87,
                ),
              ),
              SizedBox(height: 2),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withOpacity(0.2)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : Colors.black87,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton({
    required String label,
    required String tab,
    required IconData icon,
  }) {
    bool isSelected = _selectedTab == tab;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTab = tab;
          if (tab == 'view') {
            _updateSelectedItems();
            _loadData();
          } else {
            if (_departments.isEmpty && !_loadingDepartments) {
              _loadDepartments();
            }
            _clearForm();
          }
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? Colors.white : Colors.grey.shade600,
            ),
            SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainContent(bool isMobile) {
    if (_selectedTab == 'add') {
      return SingleChildScrollView(
        child: Container(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add New ${_selectedCategory.capitalize()}',
                style: TextStyle(
                  fontSize: isMobile ? 18 : 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryBlue,
                ),
              ),
              SizedBox(height: 8),
              Text(
                _getAddDescription(),
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
              SizedBox(height: 20),
              DataManagementForm(
                selectedCategory: _selectedCategory,
                firstNameController: _firstNameController,
                lastNameController: _lastNameController,
                idController: _idController,
                emailController: _emailController,
                phoneController: _phoneController,
                levelController: _levelController, // MAKE SURE THIS IS INCLUDED
                officeController: _officeController,
                faculties: _faculties,
                departments: _departments,
                filteredDepartments: _filteredDepartments,
                selectedFacultyId: _selectedFacultyId,
                selectedDepartmentId: _selectedDepartmentId,
                loadingFaculties: _loadingFaculties,
                loadingDepartments: _loadingDepartments,
                availableLevels: _availableLevels,
                onFacultySelected: _filterDepartmentsByFaculty,
                onDepartmentSelected: _onDepartmentSelected,
              ),
              SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _clearForm,
                    child: Text('Clear Form'),
                  ),
                  SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _addData,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding:
                          EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text('Add ${_selectedCategory.capitalize()}'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    } else {
      return DataManagementView(
        selectedCategory: _selectedCategory,
        selectedItems: _selectedItems,
        selectAll: _selectAll,
        isLoading: _isLoading,
        students: _filteredStudents,
        teachers: _filteredTeachers,
        deans: _filteredDeans,
        mobileBreakpoint: _mobileBreakpoint,
        toggleSelectAll: _toggleSelectAll,
        toggleItemSelection: _toggleItemSelection,
        editData: _editData,
        deleteData: _deleteData,
        getSelectedCount: _getSelectedCount,
        openGroupLevelEditDialog: _openGroupLevelEditDialog,
        buildSelectionInfo: () => _buildSelectionInfo(),
      );
    }
  }

  String _getAddDescription() {
    switch (_selectedCategory) {
      case 'student':
        return 'Add a new student with matricule, level, and academic details';
      case 'teacher':
        return 'Add a new teacher with teacher ID and academic information';
      case 'dean':
        return 'Add a new dean with dean ID and faculty assignment';
      default:
        return '';
    }
  }

  Widget _buildSelectionInfo() {
    if (_selectedCategory != 'student') return const SizedBox.shrink();

    final selectedCount = _getSelectedCount();
    if (selectedCount == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.group, size: 20, color: Colors.blue.shade700),
              const SizedBox(width: 8),
              Text(
                '$selectedCount student(s) selected',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.blue.shade700,
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => _toggleSelectAll(false),
                child: const Text('Clear All'),
              ),
              ElevatedButton(
                onPressed: _openGroupLevelEditDialog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                ),
                child: const Row(
                  children: [
                    Icon(Icons.sync, size: 16),
                    SizedBox(width: 4),
                    Text('Update Levels'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return '';
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}
