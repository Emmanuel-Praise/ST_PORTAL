// exam_create_screen.dart
import 'package:catuc/teacher/serivices/marks_service.dart';
import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';


class ExamCreateScreen extends StatefulWidget {
  final int courseId;
  final String courseCode;

  const ExamCreateScreen({
    super.key,
    required this.courseId,
    required this.courseCode,
  });

  @override
  State<ExamCreateScreen> createState() => _ExamCreateScreenState();
}

class _ExamCreateScreenState extends State<ExamCreateScreen> {
  final MarksService _marksService = MarksService();
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController(text: "Main Examination");
  final List<Map<String, dynamic>> _questions = [];
  final List<TextEditingController> _questionControllers = [];
  final List<TextEditingController> _marksControllers = [];
  
  String _selectedExamType = 'final';
  int _selectedSemester = 1;
  int _selectedYear = DateTime.now().year;
  bool _isCreating = false;
  
  final List<String> _examTypes = [
    'midterm',
    'final',
    'supplementary',
    'practical',
  ];
  
  final Map<String, String> _examTypeLabels = {
    'midterm': 'Midterm Exam',
    'final': 'Final Exam',
    'supplementary': 'Supplementary Exam',
    'practical': 'Practical Exam',
  };

  @override
  void initState() {
    super.initState();
    // Add one initial question
    _addQuestion();
  }

  @override
  void dispose() {
    _titleController.dispose();
    for (var controller in _questionControllers) {
      controller.dispose();
    }
    for (var controller in _marksControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addQuestion() {
    setState(() {
      final questionController = TextEditingController();
      final marksController = TextEditingController();
      
      _questionControllers.add(questionController);
      _marksControllers.add(marksController);
      _questions.add({
        'description': '',
        'max_marks': 0.0,
      });
    });
  }

  void _removeQuestion(int index) {
    if (_questions.length > 1) {
      setState(() {
        _questionControllers[index].dispose();
        _marksControllers[index].dispose();
        
        _questionControllers.removeAt(index);
        _marksControllers.removeAt(index);
        _questions.removeAt(index);
      });
    }
  }

  Future<void> _createExam() async {
    if (_formKey.currentState!.validate()) {
      // Validate all questions
      bool hasError = false;
      double totalMarks = 0;
      
      for (int i = 0; i < _questions.length; i++) {
        final description = _questionControllers[i].text.trim();
        final marksText = _marksControllers[i].text.trim();
        
        if (description.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Please enter description for Question ${i + 1}'),
              backgroundColor: Colors.red,
            ),
          );
          hasError = true;
          break;
        }
        
        if (marksText.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Please enter marks for Question ${i + 1}'),
              backgroundColor: Colors.red,
            ),
          );
          hasError = true;
          break;
        }
        
        final marks = double.tryParse(marksText);
        if (marks == null || marks <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Invalid marks for Question ${i + 1}'),
              backgroundColor: Colors.red,
            ),
          );
          hasError = true;
          break;
        }
        
        totalMarks += marks;
        _questions[i]['description'] = description;
        _questions[i]['max_marks'] = marks;
      }
      
      if (hasError) return;
      
      // Check total marks (should be 60 for exam)
      if (totalMarks != 60) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Total Marks Warning'),
            content: Text('Total marks are ${totalMarks.toStringAsFixed(1)}/60. Exam should total 60 marks. Continue anyway?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                ),
                child: const Text('Continue'),
              ),
            ],
          ),
        );
        
        if (confirmed != true) return;
      }
      
      setState(() {
        _isCreating = true;
      });
      
      try {
        final result = await _marksService.createExam(
          courseId: widget.courseId,
          examType: _selectedExamType,
          title: _titleController.text,
          semester: _selectedSemester,
          year: _selectedYear,
          questions: _questions,
        );
        
        if (result['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Exam created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context); // Go back to exam home
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to create exam: ${result['error']}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating exam: $e'),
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

  Widget _buildQuestionCard(int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: Theme.of(context).cardColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Question ${index + 1}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: Colors.blue,
                  ),
                ),
                if (_questions.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _removeQuestion(index),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _questionControllers[index],
              decoration: InputDecoration(
                labelText: 'Question Description',
                hintText: 'e.g., Essay, Multiple Choice, Practical Task',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.description_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter question description';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _marksControllers[index],
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Marks Allocated',
                hintText: 'e.g., 20, 15, 10',
                suffixText: 'marks',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.score_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter marks';
                }
                final marks = double.tryParse(value);
                if (marks == null || marks <= 0) {
                  return 'Please enter valid marks';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalMarks = _questions.fold<double>(0, (sum, q) => sum + (q['max_marks'] ?? 0));
    
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Create Exam - ${widget.courseCode}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Exam Type Selection
              Card(
                color: Theme.of(context).cardColor,
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Exam Details',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: _selectedExamType,
                        decoration: const InputDecoration(
                          labelText: 'Exam Type',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.type_specimen_outlined),
                        ),
                        items: _examTypes.map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Text(_examTypeLabels[type]!),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedExamType = value!;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Exam Title',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.title_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter exam title';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              value: _selectedSemester,
                              decoration: const InputDecoration(
                                labelText: 'Semester',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.school_outlined),
                              ),
                              items: const [
                                DropdownMenuItem(value: 1, child: Text('Semester 1')),
                                DropdownMenuItem(value: 2, child: Text('Semester 2')),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _selectedSemester = value!;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              value: _selectedYear,
                              decoration: const InputDecoration(
                                labelText: 'Year',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.calendar_today_outlined),
                              ),
                              items: List.generate(5, (index) {
                                final year = DateTime.now().year - 2 + index;
                                return DropdownMenuItem(
                                  value: year,
                                  child: Text(year.toString()),
                                );
                              }),
                              onChanged: (value) {
                                setState(() {
                                  _selectedYear = value!;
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
              const SizedBox(height: 24),
              
              // Questions Section
              Card(
                color: Theme.of(context).cardColor,
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Exam Questions',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: totalMarks == 60 ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: totalMarks == 60 ? Colors.green : Colors.orange,
                                width: 1,
                              ),
                            ),
                            child: Text(
                              'Total: ${totalMarks.toStringAsFixed(1)}/60',
                              style: TextStyle(
                                color: totalMarks == 60 ? Colors.green : Colors.orange,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Add questions and allocate marks for each (Total should be 60 marks)',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const SizedBox(height: 16),
                      
                      // Questions List
                      ...List.generate(_questions.length, (index) {
                        return _buildQuestionCard(index);
                      }),
                      
                      // Add Question Button
                      Center(
                        child: ElevatedButton.icon(
                          onPressed: _addQuestion,
                          icon: const Icon(Icons.add),
                          label: const Text('Add Another Question'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            foregroundColor: Colors.white,
                          ),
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
                  onPressed: _isCreating ? null : _createExam,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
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
                          'Create Exam',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                ),
              ),
              const SizedBox(height: 20),
              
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
                          'After creating the exam, you can input marks question by question in the "Input Exam Marks" section.',
                          style: TextStyle(color: Colors.blue, fontSize: 12),
                        ),
                      ),
                    ],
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