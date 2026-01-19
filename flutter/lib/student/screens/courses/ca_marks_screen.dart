// ca_marks_screen.dart - UPDATED WITH REAL DATA
import 'package:catuc/student/models/ca_marks.dart';
import 'package:catuc/student/services/ca_marks_service.dart';
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class CAMarksScreen extends StatefulWidget {
  final String courseName;
  final String courseCode;
  final int courseId;

  const CAMarksScreen({
    super.key,
    required this.courseName,
    required this.courseCode,
    required this.courseId,
  });

  @override
  State<CAMarksScreen> createState() => _CAMarksScreenState();
}

class _CAMarksScreenState extends State<CAMarksScreen> {
  List<CAMark> components = [];
  double caScoreOutOf30 = 0.0;
  double totalObtained = 0;
  double totalPossible = 0;
  bool isLoading = true;
  String error = '';
  String lastUpdated = '';
  bool hasMarks = false;

  @override
  void initState() {
    super.initState();
    _fetchCAMarks();
  }

  Future<void> _fetchCAMarks() async {
    try {
      setState(() {
        isLoading = true;
        error = '';
      });

      // Fetch real data from backend
      final data = await CAMarksService.getCAMarks(widget.courseId);
      
      if (data['success'] == true) {
        // Parse the components
        final List<dynamic> componentsData = data['components'] ?? [];
        final statistics = data['statistics'] ?? {};
        
        setState(() {
          components = componentsData.map((component) {
            return CAMark.fromJson(component);
          }).toList();
          
          caScoreOutOf30 = (statistics['ca_score_out_of_30'] ?? 0).toDouble();
          totalObtained = (statistics['total_obtained'] ?? 0).toDouble();
          totalPossible = (statistics['total_possible'] ?? 1).toDouble();
          hasMarks = data['has_marks'] ?? false;
          lastUpdated = data['last_updated'] ?? '';
          
          isLoading = false;
        });
      } else {
        setState(() {
          error = data['error'] ?? data['message'] ?? 'Failed to load CA marks';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Error: $e';
        isLoading = false;
      });
      print('❌ Error in _fetchCAMarks: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        elevation: 0,
        toolbarHeight: 80,
        title: Text(
          '${widget.courseName} (${widget.courseCode})',
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: isLoading ? null : _fetchCAMarks,
          ),
        ],
      ),
      body: _buildBody(isDark),
    );
  }

  Widget _buildBody(bool isDark) {
    if (isLoading) {
      return _buildLoading();
    }

    if (error.isNotEmpty) {
      return _buildError(isDark);
    }

    if (!hasMarks || components.isEmpty) {
      return _buildNoMarks(isDark);
    }

    return Column(
      children: [
        // TOTAL MARKS CARD
        _buildTotalMarksCard(isDark),
        
        // STATISTICS
        _buildStatistics(isDark),
        
        // CA LIST
        Expanded(
          child: _buildCAList(isDark),
        ),
      ],
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppColors.primaryBlue),
          SizedBox(height: 16),
          Text(
            'Loading CA marks...',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildError(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 50,
            ),
            SizedBox(height: 16),
            Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.red,
                fontSize: 16,
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _fetchCAMarks,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
              ),
              child: Text(
                'Try Again',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoMarks(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assignment_outlined,
              color: Colors.grey,
              size: 60,
            ),
            SizedBox(height: 16),
            Text(
              'No CA Marks Yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Continuous assessment marks will appear here\nonce they are recorded by your teacher.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _fetchCAMarks,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
              ),
              child: Text(
                'Refresh',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalMarksCard(bool isDark) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(vertical: 30),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            'TOTAL CA MARKS',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),
          Text(
            '${caScoreOutOf30.toStringAsFixed(1)} / 30',
            style: TextStyle(
              color: Colors.white,
              fontSize: 48,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            '${totalObtained.toStringAsFixed(0)} / ${totalPossible.toStringAsFixed(0)} total marks',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatistics(bool isDark) {
    final percentage = totalPossible > 0 ? (totalObtained / totalPossible * 100) : 0;
    
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            'Assessments',
            '${components.length}',
            Icons.assignment,
          ),
          _buildStatItem(
            'Average',
            '${percentage.toStringAsFixed(1)}%',
            Icons.trending_up,
          ),
          _buildStatItem(
            'Total',
            '${totalObtained.toStringAsFixed(0)}',
            Icons.star,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primaryBlue, size: 20),
        SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryBlue,
          ),
        ),
        SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildCAList(bool isDark) {
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16),
      itemCount: components.length,
      itemBuilder: (context, index) {
        final ca = components[index];
        
        return Container(
          margin: EdgeInsets.only(bottom: 12),
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSurface
                : AppColors.lightSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    ca.name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    '${ca.obtained.toStringAsFixed(ca.obtained % 1 == 0 ? 0 : 1)} / ${ca.total.toStringAsFixed(ca.total % 1 == 0 ? 0 : 1)}',
                    style: TextStyle(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text(
                '${ca.date.day}/${ca.date.month}/${ca.date.year}',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
              SizedBox(height: 8),
              LinearProgressIndicator(
                value: ca.obtained / ca.total,
                backgroundColor: Colors.grey[300],
                color: _getProgressColor(ca.percentage),
                minHeight: 6,
              ),
              SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${ca.percentage.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[700],
                    ),
                  ),
                  Text(
                    _getGradeText(ca.percentage),
                    style: TextStyle(
                      fontSize: 12,
                      color: _getProgressColor(ca.percentage),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Color _getProgressColor(double percentage) {
    if (percentage >= 80) return Colors.green;
    if (percentage >= 60) return Colors.blue;
    if (percentage >= 40) return Colors.orange;
    return Colors.red;
  }

  String _getGradeText(double percentage) {
    if (percentage >= 80) return 'Excellent';
    if (percentage >= 60) return 'Good';
    if (percentage >= 40) return 'Fair';
    return 'Needs Improvement';
  }
}