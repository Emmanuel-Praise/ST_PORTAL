// lib/student/screens/report_screen.dart
import 'dart:io';
import 'package:catuc/services/studpage_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/services/auth_service.dart';


class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  
  String _selectedReportType = 'academic';
  String? _selectedCourseId;
  String? _selectedTeacherId;
  String _facility = '';
  int _priority = 3; // 1=High, 2=Medium, 3=Low
  
  List<File> _attachments = [];
  bool _isSubmitting = false;
  
  final ImagePicker _picker = ImagePicker();
  
  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _reportTypes = [
    {'value': 'academic', 'label': 'Academic Issue'},
    {'value': 'technical', 'label': 'Technical Problem'},
    {'value': 'facility', 'label': 'Facility Issue'},
    {'value': 'harassment', 'label': 'Harassment/Bullying'},
    {'value': 'other', 'label': 'Other'},
  ];

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

// In report_screen.dart - Update the _loadCourses method
Future<void> _loadCourses() async {
  try {
    final authService = Provider.of<AuthService>(context, listen: false);
    final studpageService = StudpageService(authService);
    
    final response = await studpageService.getCoursesForReport();
    
    if (response['success'] == true) {
      setState(() {
        _courses = List<Map<String, dynamic>>.from(response['courses'] ?? []);
      });
    } else {
      // Show error but don't crash
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load courses: ${response['error'] ?? 'Unknown error'}'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  } catch (e) {
    print('Error loading courses: $e');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Note: Could not load courses: $e'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }
}

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _attachments.add(File(image.path));
        });
      }
    } catch (e) {
      print('Error picking image: $e');
    }
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final studpageService = StudpageService(authService);

      final attachmentPaths = _attachments.map((file) => file.path).toList();

      final response = await studpageService.createReport(
        title: _titleController.text,
        description: _descriptionController.text,
        reportType: _selectedReportType,
        courseId: _selectedCourseId,
        teacherId: _selectedTeacherId,
        facility: _facility,
        priority: _priority,
        attachmentPaths: attachmentPaths.isNotEmpty ? attachmentPaths : null,
      );

      if (response['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message'] ?? 'Report submitted successfully'),
              backgroundColor: Colors.green,
            ),
          );
          
          Navigator.pop(context);
        }
      } else {
        throw Exception(response['error'] ?? 'Failed to submit report');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Submit Report'),
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        elevation: 0,
      ),
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Report Type
              Text(
                'Report Type',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _reportTypes.map((type) {
                  final isSelected = _selectedReportType == type['value'];
                  return ChoiceChip(
                    label: Text(type['label']),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedReportType = type['value'];
                        // Reset course/teacher selection if not academic
                        if (type['value'] != 'academic') {
                          _selectedCourseId = null;
                          _selectedTeacherId = null;
                        }
                      });
                    },
                    backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
                    selectedColor: AppColors.primaryBlue,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : (isDark ? Colors.white : Colors.black),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Course Selection (only for academic reports)
              if (_selectedReportType == 'academic' && _courses.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Related Course (Optional)',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedCourseId,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: isDark ? Colors.grey[800] : Colors.grey[100],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        hintText: 'Select a course',
                      ),
                      items: _courses.map((course) {
                        return DropdownMenuItem<String>(
                          value: course['id'].toString(),
                          child: Text('${course['code']} - ${course['name']}'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedCourseId = value;
                          // Find teacher for selected course
                          final course = _courses.firstWhere(
                            (c) => c['id'].toString() == value,
                            orElse: () => {},
                          );
                          _selectedTeacherId = course['teacher']?['id']?.toString();
                        });
                      },
                      validator: (value) => null,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),

              // Facility (only for facility reports)
              if (_selectedReportType == 'facility')
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Facility Name',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: TextEditingController(text: _facility),
                      onChanged: (value) => _facility = value,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: isDark ? Colors.grey[800] : Colors.grey[100],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        hintText: 'e.g., Library, Lab B12, etc.',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please specify the facility';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                  ],
                ),

              // Title
              Text(
                'Title',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: isDark ? Colors.grey[800] : Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  hintText: 'Brief title of your report',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a title';
                  }
                  if (value.length < 5) {
                    return 'Title must be at least 5 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Description
              Text(
                'Description',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 6,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: isDark ? Colors.grey[800] : Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  hintText: 'Describe the issue in detail...',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a description';
                  }
                  if (value.length < 20) {
                    return 'Description must be at least 20 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Priority
              Text(
                'Priority',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('High'),
                      selected: _priority == 1,
                      onSelected: (selected) {
                        setState(() {
                          _priority = 1;
                        });
                      },
                      selectedColor: Colors.red,
                      backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
                      labelStyle: TextStyle(
                        color: _priority == 1 ? Colors.white : (isDark ? Colors.white : Colors.black),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Medium'),
                      selected: _priority == 2,
                      onSelected: (selected) {
                        setState(() {
                          _priority = 2;
                        });
                      },
                      selectedColor: Colors.orange,
                      backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
                      labelStyle: TextStyle(
                        color: _priority == 2 ? Colors.white : (isDark ? Colors.white : Colors.black),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Low'),
                      selected: _priority == 3,
                      onSelected: (selected) {
                        setState(() {
                          _priority = 3;
                        });
                      },
                      selectedColor: Colors.blue,
                      backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
                      labelStyle: TextStyle(
                        color: _priority == 3 ? Colors.white : (isDark ? Colors.white : Colors.black),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Attachments
              Text(
                'Attachments (Optional)',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              if (_attachments.isNotEmpty)
                Column(
                  children: _attachments.map((file) {
                    return ListTile(
                      leading: const Icon(Icons.attach_file),
                      title: Text(file.path.split('/').last),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          setState(() {
                            _attachments.remove(file);
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ElevatedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.attach_file),
                label: const Text('Add Attachment'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue.withOpacity(0.1),
                  foregroundColor: AppColors.primaryBlue,
                ),
              ),
              const SizedBox(height: 30),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Submit Report',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}