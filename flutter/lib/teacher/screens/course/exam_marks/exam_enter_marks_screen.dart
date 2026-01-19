// exam_enter_marks_screen.dart - FULLY SCROLLABLE MOBILE-OPTIMIZED VERSION
import 'package:catuc/teacher/serivices/marks_service.dart';
import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';

class ExamEnterMarksScreen extends StatefulWidget {
  final int courseId;
  final String courseCode;

  const ExamEnterMarksScreen({
    super.key,
    required this.courseId,
    required this.courseCode,
  });

  @override
  State<ExamEnterMarksScreen> createState() => _ExamEnterMarksScreenState();
}

class _ExamEnterMarksScreenState extends State<ExamEnterMarksScreen> {
  final MarksService _marksService = MarksService();
  List<Map<String, dynamic>> _exams = [];
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _questions = [];
  Map<String, Map<int, TextEditingController>> _marksControllers = {};
  Map<String, dynamic>? _selectedExam;
  bool _isLoading = true;
  bool _isSaving = false;
  String _error = '';
  int? _selectedQuestionId;
  int _currentQuestionIndex = 0;
  int _activeTabIndex = 0; // 0 = Enter Marks, 1 = View Exam

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  @override
  void dispose() {
    // Clean up all text controllers
    for (var studentControllers in _marksControllers.values) {
      for (var controller in studentControllers.values) {
        controller.dispose();
      }
    }
    super.dispose();
  }

  Future<void> _loadExams() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final result = await _marksService.getCourseExams(widget.courseId);

      if (result['success'] == true) {
        final examsData = result['data'] as List<dynamic>;
        setState(() {
          _exams =
              examsData.map((exam) => exam as Map<String, dynamic>).toList();
          _isLoading = false;
        });

        // Select first exam if available
        if (_exams.isNotEmpty) {
          await _selectExam(_exams.first);
        }
      } else {
        setState(() {
          _error = result['error'] ?? 'Failed to load exams';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error loading exams: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _selectExam(Map<String, dynamic> exam) async {
    setState(() {
      _selectedExam = exam;
      _students = [];
      _questions = [];
      _selectedQuestionId = null;
      _currentQuestionIndex = 0;
      _marksControllers.clear();
    });

    try {
      // Load exam details
      final examId = exam['id'];
      final detailsResult = await _marksService.getExamDetails(examId);

      if (detailsResult['success'] == true) {
        final examDetails = detailsResult['data'];
        final questionsData = examDetails['questions'] as List<dynamic>;

        setState(() {
          _questions =
              questionsData.map((q) => q as Map<String, dynamic>).toList();
          if (_questions.isNotEmpty) {
            _selectedQuestionId = _questions.first['id'];
          }
        });

        // Load students for this exam
        final studentsResult = await _marksService.getExamStudents(examId);

        if (studentsResult['success'] == true) {
          final studentsData = studentsResult['data'] as List<dynamic>;

          setState(() {
            _students = studentsData.map((student) {
              final studentMap = student as Map<String, dynamic>;
              final studentId = studentMap['id'].toString();

              // Initialize controllers for each question
              _marksControllers[studentId] = {};
              for (var question in _questions) {
                final questionId = question['id'];
                _marksControllers[studentId]![questionId] =
                    TextEditingController();

                // Pre-fill with existing marks if available
                final questionMarks =
                    studentMap['question_marks'] as List<dynamic>;
                final existingMark = questionMarks.firstWhere(
                  (qm) => qm['question_id'] == questionId,
                  orElse: () => null,
                );

                if (existingMark != null &&
                    existingMark['marks_obtained'] != null) {
                  _marksControllers[studentId]![questionId]!.text =
                      existingMark['marks_obtained'].toString();
                }
              }

              return {
                'id': studentId,
                'matricule': studentMap['matricule'],
                'name': studentMap['name'],
                'department': studentMap['department'],
                'total_exam_marks': studentMap['total_exam_marks'] ?? 0,
                'question_marks': studentMap['question_marks'] ?? [],
              };
            }).toList();
          });
        }
      }
    } catch (e) {
      print('Error loading exam details: $e');
    }
  }

  Future<void> _saveQuestionMarks() async {
    if (_selectedExam == null || _selectedQuestionId == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final examId = _selectedExam!['id'];
      final marks = <Map<String, dynamic>>[];
      bool hasError = false;

      for (var student in _students) {
        final studentId = student['id'] as String;
        final controller = _marksControllers[studentId]?[_selectedQuestionId];
        final text = controller?.text.trim() ?? '';

        if (text.isEmpty) {
          // If field is empty, mark as 0
          marks.add({
            'student_id': int.parse(studentId),
            'marks_obtained': 0.0,
          });
          continue;
        }

        final mark = double.tryParse(text);
        if (mark == null) {
          hasError = true;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Invalid marks for ${student['name']}'),
              backgroundColor: Colors.red,
            ),
          );
          break;
        }

        marks.add({
          'student_id': int.parse(studentId),
          'marks_obtained': mark,
        });
      }

      if (!hasError) {
        final result = await _marksService.saveExamQuestionMarks(
          examId: examId,
          questionId: _selectedQuestionId!,
          marks: marks,
        );

        if (result['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Marks saved successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          // Refresh the data
          if (_selectedExam != null) {
            await _selectExam(_selectedExam!);
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to save marks: ${result['error']}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving marks: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  Future<void> _submitExam() async {
    if (_selectedExam == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Submit Exam?'),
        content: const Text('You can only submit twice. Submit now?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Submit'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final examId = _selectedExam!['id'];
      final result = await _marksService.submitExam(examId);

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['data']['message'] ?? 'Exam submitted'),
            backgroundColor: Colors.green,
          ),
        );
        _loadExams(); // Refresh exams list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: ${result['error']}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _clearQuestionMarks() {
    if (_selectedQuestionId == null) return;

    for (var student in _students) {
      final studentId = student['id'] as String;
      final controller = _marksControllers[studentId]?[_selectedQuestionId];
      if (controller != null) {
        controller.clear();
      }
    }
    setState(() {});
  }

  void _fillWithSampleMarks() {
    if (_selectedQuestionId == null || _questions.isEmpty) return;

    final question = _questions[_currentQuestionIndex];
    final maxMarks = question['max_marks']?.toDouble() ?? 0;

    for (var student in _students) {
      final studentId = student['id'] as String;
      final controller = _marksControllers[studentId]?[_selectedQuestionId];
      if (controller != null) {
        // Generate sample marks between 50% and 95% of max marks
        final sampleMark = (maxMarks * (0.5 + (student.hashCode % 45) / 100))
            .toStringAsFixed(1);
        controller.text = sampleMark;
      }
    }
    setState(() {});
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _selectedQuestionId = _questions[_currentQuestionIndex]['id'];
      });
    }
  }

  void _previousQuestion() {
    if (_currentQuestionIndex > 0) {
      setState(() {
        _currentQuestionIndex--;
        _selectedQuestionId = _questions[_currentQuestionIndex]['id'];
      });
    }
  }

  // ============ VIEW EXAM SECTION ============

  Widget _buildExamDetailsView() {
    if (_selectedExam == null) {
      return const Center(
        child: Text('Please select an exam to view details'),
      );
    }

    final exam = _selectedExam!;
    final totalMarks = exam['total_question_marks'] ?? 0;
    final questionCount = exam['question_count'] ?? 0;
    final studentCount = exam['student_count'] ?? 0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Exam Header
        Card(
          elevation: 3,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exam['title'] ?? 'Exam',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${exam['exam_type']?.toString().toUpperCase()} - ${exam['course_code']}',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Semester ${exam['semester']}/${exam['year']}',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Stats Row
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                icon: Icons.question_answer,
                label: 'Questions',
                value: questionCount.toString(),
                color: Colors.blue,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildStatCard(
                icon: Icons.score,
                label: 'Total Marks',
                value: totalMarks.toString(),
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildStatCard(
                icon: Icons.people,
                label: 'Students',
                value: studentCount.toString(),
                color: Colors.purple,
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Questions List
        Card(
          elevation: 3,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Exam Questions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                if (_questions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No questions found'),
                  )
                else
                  ..._questions.map((question) {
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        child: Text('Q${question['question_number']}'),
                      ),
                      title: Text(question['description'] ?? ''),
                      subtitle: Text('${question['max_marks']} marks'),
                      trailing: Text(
                        '${question['max_marks']}m',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    );
                  }).toList(),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Students Summary
        Card(
          elevation: 3,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Students Marks Summary',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                if (_students.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No students found'),
                  )
                else
                  ..._students.map((student) {
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: Colors.grey[200],
                        child: Text(
                            student['matricule'].toString().substring(0, 2)),
                      ),
                      title: Text(
                        student['name'],
                        style: const TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(
                        student['department'] ?? '',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Text(
                        '${student['total_exam_marks'] ?? 0}/$totalMarks',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    );
                  }).toList(),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Submission Status
        Card(
          elevation: 3,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Submission Status',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      exam['is_submitted'] == true
                          ? Icons.check_circle
                          : Icons.pending,
                      color: exam['is_submitted'] == true
                          ? Colors.green
                          : Colors.orange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        exam['is_submitted'] == true
                            ? 'Exam has been submitted'
                            : 'Exam is not submitted yet',
                        style: TextStyle(
                          color: exam['is_submitted'] == true
                              ? Colors.green
                              : Colors.orange,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Submission count: ${exam['submission_count'] ?? 0}/2',
                  style: TextStyle(
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 16),
                if (exam['can_submit'] == true &&
                    !(exam['is_submitted'] ?? false))
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submitExam,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('Submit Exam Now'),
                    ),
                  ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 32), // Extra space at bottom
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Card(
      color: color.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============ UI COMPONENTS ============

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading exams...'),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 60, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              _error,
              style: const TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadExams,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.quiz_outlined, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text(
              'No Exams Created',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              'Create an exam first to input marks',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExamSelectorCard() {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Exam',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
            const SizedBox(height: 8),
            DropdownButton<Map<String, dynamic>>(
              isExpanded: true,
              value: _selectedExam,
              underline: Container(
                height: 1,
                color: Colors.grey[300],
              ),
              items: _exams.map((exam) {
                return DropdownMenuItem<Map<String, dynamic>>(
                  value: exam,
                  child: Text(
                    '${exam['title']} (Sem ${exam['semester']}/${exam['year']})',
                    style: const TextStyle(fontSize: 14),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (exam) {
                if (exam != null) {
                  _selectExam(exam);
                }
              },
            ),
            if (_selectedExam != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.info_outline,
                      color: AppColors.primaryBlue, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'Submission: ${_selectedExam!['submission_count']}/2',
                    style:
                        TextStyle(color: AppColors.primaryBlue, fontSize: 14),
                  ),
                  const Spacer(),
                  if (_selectedExam!['can_submit'] == true &&
                      _activeTabIndex == 0)
                    OutlinedButton(
                      onPressed: _submitExam,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                      ),
                      child:
                          const Text('Submit', style: TextStyle(fontSize: 14)),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionSelectorCard() {
    if (_questions.isEmpty || _activeTabIndex != 0) {
      return Container();
    }

    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Question',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _questions.asMap().entries.map((entry) {
                  final index = entry.key;
                  final question = entry.value;
                  final isSelected = question['id'] == _selectedQuestionId;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _currentQuestionIndex = index;
                        _selectedQuestionId = question['id'];
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryBlue
                            : Colors.grey[100],
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryBlue
                              : Colors.grey[300]!,
                        ),
                      ),
                      child: Text(
                        'Q${index + 1}: ${question['max_marks']}m',
                        style: TextStyle(
                          fontSize: 14,
                          color: isSelected ? Colors.white : Colors.grey[700],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (_selectedQuestionId != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_currentQuestionIndex + 1}. ${_questions[_currentQuestionIndex]['description'] ?? 'Question'}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w500, fontSize: 14),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.auto_fix_high, size: 20),
                    onPressed: _fillWithSampleMarks,
                    tooltip: 'Fill with sample marks',
                    padding: const EdgeInsets.all(8),
                  ),
                  IconButton(
                    icon: const Icon(Icons.clear_all, size: 20),
                    onPressed: _clearQuestionMarks,
                    tooltip: 'Clear all marks',
                    padding: const EdgeInsets.all(8),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios, size: 18),
                    onPressed:
                        _currentQuestionIndex > 0 ? _previousQuestion : null,
                    padding: const EdgeInsets.all(8),
                  ),
                  Text(
                    '${_currentQuestionIndex + 1}/${_questions.length}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_ios, size: 18),
                    onPressed: _currentQuestionIndex < _questions.length - 1
                        ? _nextQuestion
                        : null,
                    padding: const EdgeInsets.all(8),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStudentInputCard(Map<String, dynamic> student, int index) {
    if (_selectedQuestionId == null || _activeTabIndex != 0) return Container();

    final studentId = student['id'] as String;
    final controller = _marksControllers[studentId]?[_selectedQuestionId];
    final question = _questions[_currentQuestionIndex];
    final maxMarks = question['max_marks']?.toDouble() ?? 0.0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Student Number
            Container(
              width: 30,
              alignment: Alignment.center,
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
            ),

            // Student Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student['name'] as String,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      student['matricule'] as String,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Marks Input
            Container(
              width: 90,
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  hintText: '0',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.grey),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.grey),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: AppColors.primaryBlue),
                  ),
                  suffixText: '/${maxMarks.toInt()}',
                  suffixStyle:
                      const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnterMarksSection() {
    return ListView(
      physics: const ClampingScrollPhysics(),
      children: [
        // Exam Selector
        _buildExamSelectorCard(),

        // Question Selector
        _buildQuestionSelectorCard(),

        // Student List Header
        if (_selectedQuestionId != null && _students.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Students (${_students.length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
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
                    'Enter marks below',
                    style: TextStyle(
                      color: AppColors.primaryBlue,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Students Input List
        if (_selectedQuestionId != null && _students.isNotEmpty)
          ..._students.asMap().entries.map((entry) {
            final index = entry.key;
            final student = entry.value;
            return _buildStudentInputCard(student, index);
          }).toList(),

        // Save Button
        if (_selectedQuestionId != null && _students.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveQuestionMarks,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Save Marks for This Question',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ),

        // Bottom spacing
        SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return _buildLoading();
    if (_error.isNotEmpty) return _buildError();
    if (_exams.isEmpty) return _buildEmpty();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Exam Marks - ${widget.courseCode}',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Tab Bar
            Container(
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade300, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _activeTabIndex = 0;
                          });
                        },
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: _activeTabIndex == 0
                                    ? AppColors.primaryBlue
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                          ),
                          child: Text(
                            'Enter Marks',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: _activeTabIndex == 0
                                  ? AppColors.primaryBlue
                                  : Colors.grey,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _activeTabIndex = 1;
                          });
                        },
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: _activeTabIndex == 1
                                    ? AppColors.primaryBlue
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                          ),
                          child: Text(
                            'View Exam',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: _activeTabIndex == 1
                                  ? AppColors.primaryBlue
                                  : Colors.grey,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Main Content Area
            Expanded(
              child: _activeTabIndex == 0
                  ? _buildEnterMarksSection()
                  : _buildExamDetailsView(),
            ),
          ],
        ),
      ),
    );
  }
}
