// ca_enter_marks_screen.dart - COMPLETE FIXED VERSION
import 'package:catuc/teacher/serivices/marks_service.dart';
import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';

class CAEnterMarksScreen extends StatefulWidget {
  final int courseId;
  final String courseCode;
  final int caId;
  final String caTitle;
  final double totalMarks;

  const CAEnterMarksScreen({
    super.key,
    required this.courseId,
    required this.courseCode,
    required this.caId,
    required this.caTitle,
    required this.totalMarks,
  });

  @override
  State<CAEnterMarksScreen> createState() => _CAEnterMarksScreenState();
}

class _CAEnterMarksScreenState extends State<CAEnterMarksScreen> {
  final MarksService _marksService = MarksService();
  final Map<String, TextEditingController> _marksControllers = {};
  List<Map<String, dynamic>> _students = [];
  Map<String, String> _departments = {};
  bool _isLoading = true;
  bool _isSaving = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final result = await _marksService.getCAStudents(widget.caId);
      
      if (result['success'] == true) {
        final studentsData = result['data'] as List<dynamic>;
        
        setState(() {
          _students = studentsData.map((student) {
            final studentMap = student as Map<String, dynamic>;
            final studentId = studentMap['id'].toString();
            
            // Initialize controller with existing marks if any
            final controller = TextEditingController();
            final existingMarks = studentMap['marks_obtained'];
            if (existingMarks != null) {
              controller.text = existingMarks.toString();
            }
            
            _marksControllers[studentId] = controller;
            _departments[studentId] = studentMap['department'];
            
            return {
              'id': studentId,
              'matricule': studentMap['matricule'],
              'name': studentMap['name'],
              'department': studentMap['department'],
            };
          }).toList();
          
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = result['error'] ?? 'Failed to load students';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error loading students: $e';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    for (var controller in _marksControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Map<String, List<Map<String, dynamic>>> get _studentsByDepartment {
    final map = <String, List<Map<String, dynamic>>>{};
    for (var student in _students) {
      final dept = student['department'] as String;
      if (!map.containsKey(dept)) {
        map[dept] = [];
      }
      map[dept]!.add(student);
    }
    return map;
  }

  Future<void> _submitMarks() async {
    setState(() {
      _isSaving = true;
    });

    try {
      // Collect marks data
      final marks = <Map<String, dynamic>>[];
      bool hasError = false;
      
      for (var student in _students) {
        final studentId = student['id'] as String;
        final controller = _marksControllers[studentId];
        final text = controller?.text.trim() ?? '';
        
        if (text.isEmpty) {
          hasError = true;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Please enter marks for ${student['name']}'),
              backgroundColor: Colors.red,
            ),
          );
          break;
        }

        final mark = double.tryParse(text);
        if (mark == null || mark < 0 || mark > widget.totalMarks) {
          hasError = true;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Invalid marks for ${student['name']}. Must be between 0 and ${widget.totalMarks}'),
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
        final result = await _marksService.saveCAMarks(
          caId: widget.caId,
          marks: marks,
        );
        
        if (result['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Marks saved successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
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

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading students...'),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 60, color: Colors.red),
          SizedBox(height: 16),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _error,
              style: TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadStudents,
            child: Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentRow(Map<String, dynamic> student) {
    final studentId = student['id'] as String;
    final controller = _marksControllers[studentId]!;

    return Card(
      margin: EdgeInsets.only(bottom: 8),
      color: Theme.of(context).cardColor,
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          children: [
            // Student Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    student['name'] as String,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    student['matricule'] as String,
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            // Marks Input
            SizedBox(
              width: 100,
              child: TextFormField(
                controller: controller,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: '0-${widget.totalMarks.toInt()}',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                  suffixText: '/${widget.totalMarks.toInt()}',
                  suffixStyle: TextStyle(
                    color: Colors.grey[700],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDepartmentSection(String department, List<Map<String, dynamic>> students) {
    return Card(
      color: Theme.of(context).cardColor,
      margin: EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Department Header
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    department,
                    style: TextStyle(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  '(${students.length} students)',
                  style: TextStyle(
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Divider(height: 1),

            // Students List
            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: students.length,
              itemBuilder: (context, index) {
                return _buildStudentRow(students[index]);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return _buildLoading();
    if (_error.isNotEmpty) return _buildError();

    final studentsByDept = _studentsByDepartment;
    final deptKeys = studentsByDept.keys.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Enter CA Marks - ${widget.courseCode}',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Header Info
          Card(
            margin: EdgeInsets.all(16),
            color: Theme.of(context).cardColor,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    widget.caTitle,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Enter marks for each student (0 - ${widget.totalMarks.toInt()})',
                    style: TextStyle(
                      color: Colors.grey[700],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 12),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Total: ${widget.totalMarks.toInt()} marks',
                      style: TextStyle(
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Students by Department
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: _students.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.group_off, size: 80, color: Colors.grey.shade400),
                          SizedBox(height: 16),
                          Text(
                            'No Students Found',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      children: deptKeys
                          .map((dept) => _buildDepartmentSection(dept, studentsByDept[dept]!))
                          .toList(),
                    ),
            ),
          ),

          // Submit Button
          Container(
            padding: EdgeInsets.all(16),
            color: Theme.of(context).cardColor,
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _submitMarks,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 3,
                ),
                child: _isSaving
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Save All Marks',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}