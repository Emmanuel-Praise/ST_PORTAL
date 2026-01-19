// lib/registrar/screens/dashboard_screen.dart - COMPLETE CORRECTED VERSION
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/services/api_service.dart';
import '../screens/layout/registrar_layout.dart';
import '../widgets/stat_card.dart';

class DashboardScreen extends StatefulWidget {
  final int currentScreenIndex;
  final Function(int) onScreenChange;

  const DashboardScreen({
    super.key,
    required this.currentScreenIndex,
    required this.onScreenChange,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _studentCount = 0;
  int _teacherCount = 0;
  int _deanCount = 0;
  List<Map<String, dynamic>> _faculties = [];
  List<Map<String, dynamic>> _departments = [];
  bool _isLoading = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _loadDashboardData();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        ApiService.getFaculties(),
        ApiService.getDepartments(),
      ]);

      setState(() {
        _faculties = results[0] as List<Map<String, dynamic>>;
        _departments = results[1] as List<Map<String, dynamic>>;
        _isLoading = false;
      });

      _loadCounts();
    } catch (e) {
      print('Error loading dashboard data: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadCounts() async {
    try {
      final students = await ApiService.getStudents();
      final teachers = await ApiService.getTeachers();
      final deans = await ApiService.getDeans();

      if (mounted) {
        setState(() {
          _studentCount = students.length;
          _teacherCount = teachers.length;
          _deanCount = deans.length;
        });
      }
    } catch (e) {
      print('Error loading counts: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return RegistrarLayout(
      title: 'Dashboard',
      currentScreenIndex: widget.currentScreenIndex,
      onScreenChange: widget.onScreenChange,
      child: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryBlue,
              ),
            )
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Welcome Card
                  _buildWelcomeCard(isMobile),
                  
                  const SizedBox(height: 20),

                  // Stats Grid
                  _buildStatsGrid(isMobile),
                  
                  const SizedBox(height: 20),

                  // Quick Actions - Make these clickable
                  _buildQuickActionsWithNames(isMobile),
                  
                  const SizedBox(height: 20),

                  // Faculties Overview - Make clickable
                  if (_faculties.isNotEmpty) 
                    _buildFacultiesOverview(isMobile),
                  
                  // Departments Overview - New section
                  if (_departments.isNotEmpty)
                    _buildDepartmentsOverview(isMobile),
                ],
              ),
            ),
    );
  }

  Widget _buildWelcomeCard(bool isMobile) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryBlue, AppColors.primaryBlue.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/images/catuc_logo.png',
            width: 40,
            height: 40,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.school,
                  color: Colors.white,
                  size: 24,
                ),
              );
            },
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, Registrar!',
                  style: TextStyle(
                    fontSize: isMobile ? 16 : 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Manage institution data and records',
                  style: TextStyle(
                    fontSize: isMobile ? 12 : 13,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _loadDashboardData,
            icon: Icon(
              Icons.refresh,
              color: Colors.white,
              size: 20,
            ),
            tooltip: 'Refresh Dashboard',
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(bool isMobile) {
    final stats = [
      {
        'title': 'Students',
        'value': _studentCount.toString(),
        'icon': Icons.people_outlined,
        'color': AppColors.primaryBlue,
        'onTap': () => widget.onScreenChange(2), // Go to Data Management
      },
      {
        'title': 'Teachers',
        'value': _teacherCount.toString(),
        'icon': Icons.school_outlined,
        'color': Colors.green,
        'onTap': () => widget.onScreenChange(2), // Go to Data Management
      },
      {
        'title': 'Deans',
        'value': _deanCount.toString(),
        'icon': Icons.badge_outlined,
        'color': Colors.purple,
        'onTap': () => widget.onScreenChange(2), // Go to Data Management
      },
      {
        'title': 'Faculties',
        'value': _faculties.length.toString(),
        'icon': Icons.account_balance_outlined,
        'color': Colors.orange,
        'onTap': () => widget.onScreenChange(2), // Go to Data Management
      },
      {
        'title': 'Departments',
        'value': _departments.length.toString(),
        'icon': Icons.business_outlined,
        'color': Colors.red,
        'onTap': () => widget.onScreenChange(2), // Go to Data Management
      },
      {
        'title': 'Total Users',
        'value': (_studentCount + _teacherCount + _deanCount).toString(),
        'icon': Icons.group_outlined,
        'color': AppColors.primaryYellow,
        'onTap': () => widget.onScreenChange(2), // Go to Data Management
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isMobile ? 2 : 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: isMobile ? 1.1 : 1.3,
      ),
      itemCount: stats.length,
      itemBuilder: (context, index) {
        final stat = stats[index];
        return GestureDetector(
          onTap: stat['onTap'] as VoidCallback?,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: StatCard(
              title: stat['title'] as String,
              value: stat['value'] as String,
              icon: stat['icon'] as IconData,
              color: stat['color'] as Color,
            ),
          ),
        );
      },
    );
  }

  Widget _buildFacultiesOverview(bool isMobile) {
    final displayFaculties = _faculties.take(isMobile ? 2 : 4).toList();
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.lightSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Faculties',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.lightTextPrimary,
                ),
              ),
              GestureDetector(
                onTap: () => widget.onScreenChange(2),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'View All',
                      style: TextStyle(
                        color: AppColors.primaryBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (displayFaculties.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No faculties found',
                  style: TextStyle(
                    color: AppColors.lightTextSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: displayFaculties.map((faculty) {
                return GestureDetector(
                  onTap: () => widget.onScreenChange(2),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Container(
                      width: isMobile ? 140 : 150,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              Icons.school_outlined,
                              color: AppColors.primaryBlue,
                              size: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            faculty['name']?.toString() ?? 'Faculty',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.lightTextPrimary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Code: ${faculty['code'] ?? 'N/A'}',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildDepartmentsOverview(bool isMobile) {
    final displayDepartments = _departments.take(isMobile ? 2 : 4).toList();
    
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.lightSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Departments',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.lightTextPrimary,
                ),
              ),
              GestureDetector(
                onTap: () => widget.onScreenChange(2),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'View All',
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (displayDepartments.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No departments found',
                  style: TextStyle(
                    color: AppColors.lightTextSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: displayDepartments.map((department) {
                return GestureDetector(
                  onTap: () => widget.onScreenChange(2),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Container(
                      width: isMobile ? 140 : 150,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              Icons.business_outlined,
                              color: Colors.green,
                              size: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            department['name']?.toString() ?? 'Department',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.lightTextPrimary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Code: ${department['code'] ?? 'N/A'}',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsWithNames(bool isMobile) {
    final actions = [
      {
        'icon': Icons.person_add,
        'label': 'Add Student',
        'color': AppColors.primaryBlue,
        'onTap': () => widget.onScreenChange(2),
      },
      {
        'icon': Icons.school,
        'label': 'Add Teacher',
        'color': Colors.green,
        'onTap': () => widget.onScreenChange(2),
      },
      {
        'icon': Icons.badge,
        'label': 'Add Dean',
        'color': Colors.purple,
        'onTap': () => widget.onScreenChange(2),
      },
      {
        'icon': Icons.assignment,
        'label': 'Requests',
        'color': AppColors.primaryYellow,
        'onTap': () => widget.onScreenChange(1),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.lightTextPrimary,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isMobile ? 2 : 4,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: isMobile ? 1.6 : 1.4,
          ),
          itemCount: actions.length,
          itemBuilder: (context, index) {
            final action = actions[index];
            return _CompactActionButton(
              icon: action['icon'] as IconData,
              label: action['label'] as String,
              color: action['color'] as Color,
              onTap: action['onTap'] as VoidCallback,
            );
          },
        ),
      ],
    );
  }
}

class _CompactActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _CompactActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}