// ca_create_screen.dart - UPDATED
import 'package:catuc/teacher/screens/course/ca_marks/ca_enter_marks_screen.dart';
import 'package:catuc/teacher/serivices/marks_service.dart';

import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';

class CACreateScreen extends StatefulWidget {
  final int courseId;
  final String courseCode;

  const CACreateScreen({
    super.key,
    required this.courseId,
    required this.courseCode,
  });

  @override
  State<CACreateScreen> createState() => _CACreateScreenState();
}

class _CACreateScreenState extends State<CACreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _totalMarksController = TextEditingController();
  final MarksService _marksService = MarksService();
  bool _isCreating = false;

  Future<void> _createCA() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isCreating = true;
      });
      
      try {
        final title = _titleController.text;
        final totalMarks = double.parse(_totalMarksController.text);
        
        final result = await _marksService.createCA(
          courseId: widget.courseId,
          title: title,
          totalMarks: totalMarks,
        );
        
        if (result['success'] == true) {
          final responseData = result['data'];
          final caId = responseData['id'];
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('CA "$title" created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          
          // Navigate to enter marks screen
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => CAEnterMarksScreen(
                courseId: widget.courseId,
                courseCode: widget.courseCode,
                caId: caId,
                caTitle: title,
                totalMarks: totalMarks,
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to create CA: ${result['error']}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating CA: $e'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        setState(() {
          _isCreating = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _totalMarksController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Create CA - ${widget.courseCode}',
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
                'Create New CA',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).textTheme.headlineSmall?.color,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Set up a new Continuous Assessment',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
              const SizedBox(height: 30),

              // CA Title
              Text(
                'CA Title',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).textTheme.titleMedium?.color,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  hintText: 'e.g., Quiz 1, Assignment 2, Midterm Test',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter CA title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Total Marks
              Text(
                'Total Marks',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).textTheme.titleMedium?.color,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _totalMarksController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: 'e.g., 20, 30, 50',
                  suffixText: 'marks',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter total marks';
                  }
                  final marks = double.tryParse(value);
                  if (marks == null || marks <= 0) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 30),

              // Info Card
              Card(
                color: Colors.blue[50],
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'After creating the CA, you will be taken to enter marks for each student.',
                          style: TextStyle(color: Colors.blue, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Create Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isCreating ? null : _createCA,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 3,
                  ),
                  child: _isCreating
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Create CA & Enter Marks',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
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