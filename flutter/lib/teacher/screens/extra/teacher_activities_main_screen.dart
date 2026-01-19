import 'package:catuc/teacher/screens/extra/teacher_activities_screen.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';

import 'teacher_activities_list_screen.dart';

class TeacherActivitiesMainScreen extends StatelessWidget {
  final String teacherId;
  final VoidCallback? onActivityChanged;

  const TeacherActivitiesMainScreen({
    super.key,
    required this.teacherId,
    this.onActivityChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('Activities'),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: () {
              if (onActivityChanged != null) {
                onActivityChanged!();
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: isDark
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.grey.shade900,
                      Colors.black,
                    ],
                  )
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.blue.shade50,
                      Colors.grey.shade50,
                    ],
                  ),
          ),
          child: SingleChildScrollView(
            // Wrap with SingleChildScrollView
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start, // Changed from center
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header - Made it more compact
                Container(
                  margin: EdgeInsets.only(bottom: 20), // Reduced from 30
                  child: Column(
                    children: [
                      Icon(
                        Icons.sports_soccer,
                        size: 50, // Reduced from 60
                        color: AppColors.primaryBlue,
                      ),
                      SizedBox(height: 8), // Reduced from 10
                      Text(
                        'Manage Activities',
                        style: TextStyle(
                          fontSize: 22, // Reduced from 24
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      SizedBox(height: 4), // Reduced from 5
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          'Create, view, and manage your activities',
                          style: TextStyle(
                            fontSize: 13, // Reduced from 14
                            color:
                                isDark ? Colors.white70 : Colors.grey.shade600,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                        ),
                      ),
                    ],
                  ),
                ),

                // Create Activity Card
                _buildActionCard(
                  context: context,
                  icon: Icons.add_circle_outline,
                  title: 'Create New Activity',
                  subtitle: 'Create sports, clubs or events',
                  color: AppColors.primaryBlue,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CreateActivityScreen(
                          teacherId: teacherId,
                          onActivityCreated: onActivityChanged,
                        ),
                      ),
                    );
                  },
                ),
                SizedBox(height: 16), // Reduced from 20

                // View Activities Card
                _buildActionCard(
                  context: context,
                  icon: Icons.list_alt,
                  title: 'View My Activities',
                  subtitle: 'See all your created activities',
                  color: Colors.green,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TeacherActivitiesListScreen(
                          teacherId: teacherId,
                          onActivityDeleted: onActivityChanged,
                        ),
                      ),
                    );
                  },
                ),
                SizedBox(height: 16), // Reduced from 20

                // Manage Activities Card
                _buildActionCard(
                  context: context,
                  icon: Icons.edit_calendar,
                  title: 'Manage Activities',
                  subtitle: 'Edit or delete existing activities',
                  color: Colors.orange,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TeacherActivitiesListScreen(
                          teacherId: teacherId,
                          onActivityDeleted: onActivityChanged,
                        ),
                      ),
                    );
                  },
                ),

                // Info Text
                Padding(
                  padding: const EdgeInsets.only(
                      top: 24, bottom: 16), // Added bottom padding
                  child: Text(
                    'Tip: Activities can be sports, clubs, or special events that you organize for students.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white60 : Colors.grey.shade500,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                // Add some extra space at the bottom for better scrolling
                SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      elevation: 3, // Reduced from 4
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12), // Reduced from 15
      ),
      margin: EdgeInsets.only(bottom: 8), // Added margin for better spacing
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12), // Reduced from 15
        splashColor: color.withOpacity(0.1),
        highlightColor: color.withOpacity(0.05),
        child: Container(
          padding: const EdgeInsets.all(16), // Reduced from 20
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12), // Reduced from 15
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      color.withOpacity(0.15),
                      color.withOpacity(0.05),
                    ]
                  : [
                      color.withOpacity(0.1),
                      Colors.white,
                    ],
            ),
            border: Border.all(
              color: color.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 50, // Reduced from 60
                height: 50, // Reduced from 60
                decoration: BoxDecoration(
                  color: color.withOpacity(isDark ? 0.2 : 0.15),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.2),
                      blurRadius: 8, // Reduced from 10
                      offset: Offset(0, 3), // Reduced from 4
                    ),
                  ],
                ),
                child: Icon(
                  icon,
                  size: 24, // Reduced from 30
                  color: color,
                ),
              ),
              SizedBox(width: 16), // Reduced from 20
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16, // Reduced from 18
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 4), // Reduced from 5
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13, // Reduced from 14
                        color: isDark ? Colors.white70 : Colors.grey.shade600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8),
              Container(
                width: 36, // Reduced from 40
                height: 36, // Reduced from 40
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_ios,
                  size: 16, // Reduced from 18
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
