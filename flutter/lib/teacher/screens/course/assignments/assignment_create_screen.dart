// lib/teacher/screens/course/assignments/assignment_create_screen.dart
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/teacher/serivices/assignment_service.dart';
import 'package:catuc/services/auth_service.dart';

class AssignmentCreateScreen extends StatefulWidget {
  final int courseId;
  final String courseCode;

  const AssignmentCreateScreen({
    super.key,
    required this.courseId,
    required this.courseCode,
  });

  @override
  State<AssignmentCreateScreen> createState() => _AssignmentCreateScreenState();
}

class _AssignmentCreateScreenState extends State<AssignmentCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _totalPointsController = TextEditingController(text: '100');

  DateTime? _selectedDueDate;
  DateTime? _selectedSubmissionDeadline;
  bool _isPublished = true;
  bool _isSubmitting = false;

  final AssignmentService _assignmentService = AssignmentService();
  final AuthService _authService = AuthService();

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _instructionsController.dispose();
    _totalPointsController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context, bool isDueDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      // Now select time
      final TimeOfDay? time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: 17, minute: 0), // 5:00 PM
      );

      if (time != null) {
        final DateTime fullDateTime = DateTime(
          picked.year,
          picked.month,
          picked.day,
          time.hour,
          time.minute,
        );

        setState(() {
          if (isDueDate) {
            _selectedDueDate = fullDateTime;
          } else {
            _selectedSubmissionDeadline = fullDateTime;
          }
        });
      }
    }
  }

Future<void> _submitAssignment() async {
  if (!_formKey.currentState!.validate()) {
    return;
  }

  if (_selectedDueDate == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please select a due date'),
        backgroundColor: Colors.red,
      ),
    );
    return;
  }

  setState(() {
    _isSubmitting = true;
  });

  try {
    // Get teacher ID
    final teacherId = await _authService.getMatricForMessaging();
    
    if (teacherId == null || teacherId.isEmpty) {
      throw Exception('Teacher ID not found');
    }

    // Helper function to format DateTime for Django
    String _formatForDjango(DateTime dt) {
      // Format: "2024-01-01 10:00:00" (Django expects this format without timezone)
      return "${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}";
    }

    // Prepare assignment data
    final assignmentData = {
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'instructions': _instructionsController.text.trim().isNotEmpty
          ? _instructionsController.text.trim()
          : null,
      'total_points': int.parse(_totalPointsController.text),
      'due_date': _formatForDjango(_selectedDueDate!),
      'submission_deadline': _selectedSubmissionDeadline != null
          ? _formatForDjango(_selectedSubmissionDeadline!)
          : null,
      'is_published': _isPublished,
    };

    print('📤 Sending assignment data: $assignmentData');

    // Create assignment via API
    final response = await _assignmentService.createAssignment(
      widget.courseId,
      teacherId,
      assignmentData,
    );

    if (response['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Assignment "${_titleController.text}" created successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true); // Return success
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create assignment: ${response['error']}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error creating assignment: $e'),
        backgroundColor: Colors.red,
      ),
    );
  } finally {
    setState(() {
      _isSubmitting = false;
    });
  }
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'New Assignment - ${widget.courseCode}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Create New Assignment',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).textTheme.headlineSmall?.color,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Fill in the details below',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                    ),
              ),
              const SizedBox(height: 30),

              // Title Field
              Text(
                'Assignment Title *',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  hintText: 'e.g., Midterm Quiz, Project Submission',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter assignment title';
                  }
                  if (value.trim().length < 3) {
                    return 'Title must be at least 3 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Description Field
              Text(
                'Description *',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Provide a brief description of the assignment...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter assignment description';
                  }
                  if (value.trim().length < 10) {
                    return 'Description must be at least 10 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Instructions Field (Optional)
              Text(
                'Detailed Instructions (Optional)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _instructionsController,
                maxLines: 6,
                decoration: InputDecoration(
                  hintText:
                      'Provide detailed instructions, requirements, grading criteria...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                ),
              ),
              const SizedBox(height: 20),

              // Total Points
              Text(
                'Total Points *',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _totalPointsController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: 'e.g., 100',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter total points';
                  }
                  final points = int.tryParse(value);
                  if (points == null || points <= 0) {
                    return 'Please enter a valid positive number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Due Date Selection
              Text(
                'Due Date & Time *',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
              ),
              const SizedBox(height: 8),
              Card(
                color: Theme.of(context).cardColor,
                child: ListTile(
                  leading: Icon(
                    Icons.calendar_today_outlined,
                    color: AppColors.primaryBlue,
                  ),
                  title: Text(
                    _selectedDueDate == null
                        ? 'Select due date and time'
                        : '${_selectedDueDate!.day}/${_selectedDueDate!.month}/${_selectedDueDate!.year} ${_selectedDueDate!.hour.toString().padLeft(2, '0')}:${_selectedDueDate!.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: _selectedDueDate == null
                          ? Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.color
                              ?.withOpacity(0.5)
                          : Theme.of(context).textTheme.bodyMedium?.color,
                    ),
                  ),
                  trailing: Icon(
                    Icons.arrow_drop_down,
                    color: Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                  onTap: () => _selectDate(context, true),
                ),
              ),
              const SizedBox(height: 16),

              // Submission Deadline (Optional)
              Text(
                'Submission Deadline (Optional)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Students cannot submit after this deadline (defaults to due date)',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
              ),
              const SizedBox(height: 8),
              Card(
                color: Theme.of(context).cardColor,
                child: ListTile(
                  leading: Icon(
                    Icons.timer_outlined,
                    color: AppColors.primaryBlue,
                  ),
                  title: Text(
                    _selectedSubmissionDeadline == null
                        ? 'Same as due date'
                        : '${_selectedSubmissionDeadline!.day}/${_selectedSubmissionDeadline!.month}/${_selectedSubmissionDeadline!.year} ${_selectedSubmissionDeadline!.hour.toString().padLeft(2, '0')}:${_selectedSubmissionDeadline!.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: _selectedSubmissionDeadline == null
                          ? Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.color
                              ?.withOpacity(0.5)
                          : Theme.of(context).textTheme.bodyMedium?.color,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_selectedSubmissionDeadline != null)
                        IconButton(
                          icon: Icon(Icons.clear, size: 20),
                          onPressed: () {
                            setState(() {
                              _selectedSubmissionDeadline = null;
                            });
                          },
                        ),
                      Icon(
                        Icons.arrow_drop_down,
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                    ],
                  ),
                  onTap: () => _selectDate(context, false),
                ),
              ),
              const SizedBox(height: 20),

              // Publish toggle
              Row(
                children: [
                  Switch(
                    value: _isPublished,
                    onChanged: (value) {
                      setState(() {
                        _isPublished = value;
                      });
                    },
                    activeColor: AppColors.primaryBlue,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Publish immediately',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).textTheme.bodyMedium?.color,
                        ),
                  ),
                  const Spacer(),
                  if (!_isPublished)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'DRAFT',
                        style: TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 30),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitAssignment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 3,
                  ),
                  child: _isSubmitting
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Create Assignment',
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
}
