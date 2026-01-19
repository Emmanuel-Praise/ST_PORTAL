// lib/dean/screens/dashboard_screen.dart - RESPONSIVE VERSION WITH CORRECT COLORS & LOGO
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/dean/services/dean_api_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DeanApiService _apiService = DeanApiService();
  Map<String, dynamic> _dashboardData = {};
  bool _isLoading = true;
  bool _isRefreshing = false;
  String _error = '';
  String? _currentDeanId;
  List<Map<String, dynamic>> _recentActivities = [];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = '';
      });

      print('🔄 Loading dashboard data...');

      // Get current dean ID
      final deanId = await _apiService.getCurrentDeanId();
      if (deanId == null) {
        throw Exception('Dean ID not found. Please login again.');
      }

      _currentDeanId = deanId;
      print('🔍 Current dean ID: $_currentDeanId');

      // Load dashboard data using dean ID
      final dashboardData =
          await _apiService.getDashboardStats(_currentDeanId!);

      print('✅ Dashboard data received successfully');

      // Load additional data if available
      await _loadAdditionalData();

      setState(() {
        _dashboardData = dashboardData;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error loading dashboard: $e');
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _loadAdditionalData() async {
    try {
      // Try to get recent activities (announcements)
      final announcements =
          await _apiService.getAnnouncementsForCurrentFaculty();
      if (announcements['success'] == true) {
        final List<dynamic> announcementsList =
            announcements['announcements'] ?? [];
        _recentActivities = announcementsList.take(3).map((item) {
          return {
            'type': 'announcement',
            'title': item['title'] ?? 'Announcement',
            'description': item['content'] ?? '',
            'date': item['created_at'] ?? 'Recently',
            'icon': Icons.announcement,
            'color': AppColors.primaryBlue,
          };
        }).toList();
      }
    } catch (e) {
      print('⚠️ Could not load additional data: $e');
      // Use mock data if API fails
      _recentActivities = [
        {
          'type': 'info',
          'title': 'Welcome to CATUC Dean Portal',
          'description': 'Start managing your faculty activities',
          'date': 'Today',
          'icon': Icons.info,
          'color': AppColors.primaryBlue,
        },
      ];
    }
  }

  void _refreshData() async {
    setState(() {
      _isRefreshing = true;
      _error = '';
    });
    await _loadDashboardData();
    setState(() {
      _isRefreshing = false;
    });
  }

  // Calculate responsive font size based on screen width
  double _responsiveFontSize(BuildContext context, double baseSize) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 400) return baseSize * 0.8;
    if (screenWidth < 600) return baseSize * 0.9;
    if (screenWidth > 1200) return baseSize * 1.3;
    return baseSize;
  }

  // Calculate responsive padding based on screen width
  double _responsivePadding(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 400) return 8.0;
    if (screenWidth < 600) return 12.0;
    if (screenWidth > 1200) return 24.0;
    return 16.0;
  }

  // Calculate responsive icon size based on screen width
  double _responsiveIconSize(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 400) return 14.0;
    if (screenWidth < 600) return 16.0;
    if (screenWidth > 1200) return 22.0;
    return 18.0;
  }

  // Calculate card width based on screen width
  double _responsiveCardWidth(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final padding = _responsivePadding(context);
    final availableWidth = screenWidth - (padding * 2);

    // For small screens: 2 cards per row, medium: 4 cards, large: 4 cards with more width
    if (screenWidth < 600) {
      return (availableWidth / 2) - 8; // 2 cards with spacing
    } else {
      return (availableWidth / 4) - 12; // 4 cards with spacing
    }
  }

  // Calculate card height based on width (maintain aspect ratio)
  double _responsiveCardHeight(BuildContext context) {
    return _responsiveCardWidth(context) * 0.8; // 0.8 aspect ratio
  }

  Widget _buildStatCard({
    required BuildContext context,
    required String title,
    required int value,
    required IconData icon,
    required Color color,
    String? subtitle,
    VoidCallback? onTap,
  }) {
    final cardWidth = _responsiveCardWidth(context);
    final cardHeight = _responsiveCardHeight(context);
    final fontSizeValue = _responsiveFontSize(context, 18);
    final fontSizeTitle = _responsiveFontSize(context, 12);
    final fontSizeSubtitle = _responsiveFontSize(context, 10);
    final iconSize = _responsiveIconSize(context) * 0.8;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: cardWidth,
      height: cardHeight,
      margin: EdgeInsets.only(right: _responsiveFontSize(context, 8)),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_responsiveFontSize(context, 8)),
        ),
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(_responsiveFontSize(context, 8)),
          child: Padding(
            padding: EdgeInsets.all(_responsiveFontSize(context, 8)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: color, size: iconSize),
                    if (_isRefreshing)
                      SizedBox(
                        width: _responsiveFontSize(context, 12),
                        height: _responsiveFontSize(context, 12),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: _responsiveFontSize(context, 6)),
                Text(
                  value.toString(),
                  style: TextStyle(
                    fontSize: fontSizeValue,
                    fontWeight: FontWeight.bold,
                    height: 1.1,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: _responsiveFontSize(context, 4)),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: fontSizeTitle,
                    color: isDark ? AppColors.darkTextSecondary : Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  SizedBox(height: _responsiveFontSize(context, 2)),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: fontSizeSubtitle,
                      color: isDark ? AppColors.darkTextSecondary.withOpacity(0.7) : Colors.grey.shade500,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActivityItem(
      BuildContext context, Map<String, dynamic> activity) {
    final fontSizeTitle = _responsiveFontSize(context, 13);
    final fontSizeDescription = _responsiveFontSize(context, 11);
    final fontSizeDate = _responsiveFontSize(context, 10);
    final iconSize = _responsiveIconSize(context) * 0.8;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListTile(
      leading: Container(
        padding: EdgeInsets.all(_responsiveFontSize(context, 6)),
        decoration: BoxDecoration(
          color: activity['color'].withOpacity(0.1),
          borderRadius: BorderRadius.circular(_responsiveFontSize(context, 6)),
        ),
        child: Icon(
          activity['icon'] ?? Icons.info,
          color: activity['color'],
          size: iconSize,
        ),
      ),
      title: Text(
        activity['title'] ?? 'Activity',
        style: TextStyle(
          fontSize: fontSizeTitle,
          fontWeight: FontWeight.w500,
          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        activity['description'] ?? '',
        style: TextStyle(
          fontSize: fontSizeDescription,
          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        activity['date'] ?? '',
        style: TextStyle(
          fontSize: fontSizeDate,
          color: isDark ? AppColors.darkTextSecondary : Colors.grey.shade500,
        ),
      ),
      contentPadding:
          EdgeInsets.symmetric(vertical: _responsiveFontSize(context, 2)),
    );
  }

  Widget _buildLoadingScreen(BuildContext context) {
    final fontSize = _responsiveFontSize(context, 16);
    final fontSizeSmall = _responsiveFontSize(context, 14);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColors.primaryBlue),
            SizedBox(height: _responsiveFontSize(context, 20)),
            Text(
              'Loading dashboard...',
              style: TextStyle(
                color: isDark ? AppColors.darkTextSecondary : Colors.grey[600],
                fontSize: fontSize,
              ),
            ),
            if (_currentDeanId != null) ...[
              SizedBox(height: _responsiveFontSize(context, 10)),
              Text(
                'Dean ID: $_currentDeanId',
                style: TextStyle(
                  color: isDark ? AppColors.darkTextSecondary : Colors.grey[500],
                  fontSize: fontSizeSmall,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen(BuildContext context) {
    final fontSizeLarge = _responsiveFontSize(context, 20);
    final fontSizeMedium = _responsiveFontSize(context, 16);
    final fontSizeSmall = _responsiveFontSize(context, 14);
    final iconSize = _responsiveIconSize(context) * 3;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(_responsivePadding(context)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: iconSize, color: Colors.red),
              SizedBox(height: _responsiveFontSize(context, 20)),
              Text(
                'Failed to Load Dashboard',
                style: TextStyle(
                  fontSize: fontSizeLarge,
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
              SizedBox(height: _responsiveFontSize(context, 10)),
              Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: _responsiveFontSize(context, 20)),
                child: Text(
                  _error,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark ? AppColors.darkTextSecondary : Colors.grey[700],
                    fontSize: fontSizeMedium,
                  ),
                ),
              ),
              SizedBox(height: _responsiveFontSize(context, 30)),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: _loadDashboardData,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      padding: EdgeInsets.symmetric(
                        horizontal: _responsiveFontSize(context, 30),
                        vertical: _responsiveFontSize(context, 12),
                      ),
                    ),
                    child: Text(
                      'Try Again',
                      style: TextStyle(fontSize: fontSizeMedium, color: Colors.white),
                    ),
                  ),
                  SizedBox(width: _responsiveFontSize(context, 10)),
                  TextButton(
                    onPressed: () {
                      Navigator.maybePop(context);
                    },
                    child: Text(
                      'Go Back',
                      style: TextStyle(
                        fontSize: fontSizeMedium,
                        color: isDark ? AppColors.primaryYellow : AppColors.primaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return _buildLoadingScreen(context);
    }

    if (_error.isNotEmpty) {
      return _buildErrorScreen(context);
    }

    // Extract data with safe defaults
    final stats = _dashboardData['stats'] ?? {};
    final faculty = _dashboardData['faculty'] ?? {};
    final dean = _dashboardData['dean'] ?? {};
    final departments = _dashboardData['departments'] ?? [];

    final deanName =
        '${dean['title'] ?? 'Prof'} ${dean['first_name'] ?? ''} ${dean['last_name'] ?? ''}';
    final facultyName = faculty['name']?.toString() ?? 'Faculty';
    final facultyCode = faculty['code']?.toString() ?? '';

    final padding = _responsivePadding(context);
    final fontSizeTitle = _responsiveFontSize(context, 14);
    final fontSizeNormal = _responsiveFontSize(context, 12);
    final fontSizeSmall = _responsiveFontSize(context, 11);
    final fontSizeXSmall = _responsiveFontSize(context, 10);
    final iconSize = _responsiveIconSize(context);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        color: AppColors.primaryBlue,
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Header with Logo
              Container(
                padding: EdgeInsets.all(_responsiveFontSize(context, 12)),
                decoration: BoxDecoration(
                  color: isDark 
                      ? AppColors.darkSurface 
                      : AppColors.primaryBlue.withOpacity(0.08),
                  borderRadius:
                      BorderRadius.circular(_responsiveFontSize(context, 8)),
                  border: isDark 
                      ? Border.all(color: Colors.white10)
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Logo and Welcome Text
                    Expanded(
                      child: Row(
                        children: [
                          // CATUC Logo
                          Container(
                            width: _responsiveFontSize(context, 40),
                            height: _responsiveFontSize(context, 40),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(_responsiveFontSize(context, 6)),
                              color: isDark ? Colors.white10 : Colors.white,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(_responsiveFontSize(context, 6)),
                              child: Image.asset(
                                'assets/images/catuc_logo.png',
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: AppColors.primaryBlue,
                                    child: Center(
                                      child: Text(
                                        'CATUC',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: _responsiveFontSize(context, 10),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          SizedBox(width: _responsiveFontSize(context, 12)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Welcome back,',
                                  style: TextStyle(
                                    fontSize: fontSizeNormal,
                                    color: isDark ? AppColors.darkTextSecondary : Colors.grey.shade600,
                                  ),
                                ),
                                SizedBox(height: _responsiveFontSize(context, 2)),
                                Text(
                                  deanName,
                                  style: TextStyle(
                                    fontSize: fontSizeTitle,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: _responsiveFontSize(context, 2)),
                                Row(
                                  children: [
                                    Icon(Icons.school,
                                        size: fontSizeNormal,
                                        color: AppColors.primaryBlue),
                                    SizedBox(width: _responsiveFontSize(context, 4)),
                                    Expanded(
                                      child: Text(
                                        '$facultyName ${facultyCode.isNotEmpty ? '($facultyCode)' : ''}',
                                        style: TextStyle(
                                          fontSize: fontSizeSmall,
                                          color: isDark ? AppColors.darkTextSecondary : Colors.grey.shade600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Refresh Button
                    IconButton(
                      icon: Icon(
                        _isRefreshing ? Icons.refresh : Icons.refresh,
                        color: AppColors.primaryBlue,
                        size: iconSize,
                      ),
                      onPressed: _isRefreshing ? null : _refreshData,
                      tooltip: 'Refresh',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),

              SizedBox(height: _responsiveFontSize(context, 16)),

              // Faculty Overview Section
              Text(
                'Faculty Overview',
                style: TextStyle(
                  fontSize: fontSizeTitle,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                ),
              ),
              SizedBox(height: _responsiveFontSize(context, 8)),

              // Responsive grid layout for stats cards
              LayoutBuilder(
                builder: (context, constraints) {
                  final availableWidth = constraints.maxWidth;
                  final cardsPerRow = availableWidth < 600 ? 2 : 4;
                  final cardWidth = (availableWidth / cardsPerRow) -
                      (_responsiveFontSize(context, 8) * (cardsPerRow - 1));

                  return Wrap(
                    spacing: _responsiveFontSize(context, 8),
                    runSpacing: _responsiveFontSize(context, 8),
                    children: [
                      _buildStatCard(
                        context: context,
                        title: 'Students',
                        value: stats['students'] ?? 0,
                        icon: Icons.school,
                        color: AppColors.primaryBlue,
                        subtitle: 'Enrolled',
                        onTap: () {
                          Navigator.pushNamed(context, '/students');
                        },
                      ),
                      _buildStatCard(
                        context: context,
                        title: 'Teachers',
                        value: stats['teachers'] ?? 0,
                        icon: Icons.people,
                        color: Colors.green,
                        subtitle: 'Faculty',
                        onTap: () {
                          Navigator.pushNamed(context, '/teachers');
                        },
                      ),
                      _buildStatCard(
                        context: context,
                        title: 'Departments',
                        value: stats['departments'] ?? departments.length,
                        icon: Icons.business,
                        color: Colors.purple,
                        subtitle: 'Units',
                        onTap: () {
                          if (departments.isNotEmpty) {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                                title: Text(
                                  'Departments',
                                  style: TextStyle(
                                      fontSize: _responsiveFontSize(context, 16),
                                      color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                  ),
                                ),
                                content: SizedBox(
                                  width: double.maxFinite,
                                  child: ListView.builder(
                                    shrinkWrap: true,
                                    itemCount: departments.length,
                                    itemBuilder: (context, index) {
                                      final dept = departments[index];
                                      return ListTile(
                                        title: Text(
                                          dept['name'] ?? 'Department',
                                          style: TextStyle(
                                              fontSize: _responsiveFontSize(context, 14),
                                              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                          ),
                                        ),
                                        subtitle: dept['code'] != null
                                            ? Text(
                                                'Code: ${dept['code']}',
                                                style: TextStyle(
                                                    fontSize: _responsiveFontSize(context, 12),
                                                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                                ),
                                              )
                                            : null,
                                      );
                                    },
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: Text(
                                      'Close',
                                      style: TextStyle(
                                          fontSize: _responsiveFontSize(context, 14),
                                          color: AppColors.primaryBlue,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                        },
                      ),
        
                    ],
                  );
                },
              ),

              SizedBox(height: _responsiveFontSize(context, 20)),

              // Recent Activities Section
              if (_recentActivities.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent Activities',
                      style: TextStyle(
                        fontSize: fontSizeTitle,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/announcements');
                      },
                      child: Text(
                        'View All',
                        style: TextStyle(
                          fontSize: fontSizeSmall,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: _responsiveFontSize(context, 8)),
                Card(
                  elevation: 1,
                  color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  child: Padding(
                    padding: EdgeInsets.all(_responsiveFontSize(context, 8)),
                    child: Column(
                      children: _recentActivities
                          .map((activity) =>
                              _buildActivityItem(context, activity))
                          .toList(),
                    ),
                  ),
                ),
                SizedBox(height: _responsiveFontSize(context, 16)),
              ],

              // Departments Section
              if (departments.isNotEmpty) ...[
                Text(
                  'Departments',
                  style: TextStyle(
                    fontSize: fontSizeTitle,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
                SizedBox(height: _responsiveFontSize(context, 8)),
                Wrap(
                  spacing: _responsiveFontSize(context, 6),
                  runSpacing: _responsiveFontSize(context, 6),
                  children: departments.take(8).map<Widget>((dept) {
                    return Chip(
                      label: Text(
                        dept['name']?.toString() ?? 'Department',
                        style: TextStyle(
                          fontSize: fontSizeSmall,
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      backgroundColor: AppColors.primaryBlue.withOpacity(isDark ? 0.2 : 0.1),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                            _responsiveFontSize(context, 6)),
                      ),
                    );
                  }).toList(),
                ),
                if (departments.length > 8) ...[
                  SizedBox(height: _responsiveFontSize(context, 6)),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                            title: Text(
                              'All Departments',
                              style: TextStyle(
                                  fontSize: _responsiveFontSize(context, 16),
                                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                              ),
                            ),
                            content: SizedBox(
                              width: double.maxFinite,
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: departments.length,
                                itemBuilder: (context, index) {
                                  final dept = departments[index];
                                  return ListTile(
                                    title: Text(
                                      dept['name'] ?? 'Department',
                                      style: TextStyle(
                                          fontSize: _responsiveFontSize(context, 14),
                                          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                      ),
                                    ),
                                    subtitle: dept['code'] != null
                                        ? Text(
                                            'Code: ${dept['code']}',
                                            style: TextStyle(
                                                fontSize: _responsiveFontSize(context, 12),
                                                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                            ),
                                          )
                                        : null,
                                  );
                                },
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: Text(
                                  'Close',
                                  style: TextStyle(
                                      fontSize: _responsiveFontSize(context, 14),
                                      color: AppColors.primaryBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                      child: Text(
                        '+ ${departments.length - 8} more',
                        style: TextStyle(
                          fontSize: fontSizeSmall,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  ),
                ],
                SizedBox(height: _responsiveFontSize(context, 16)),
              ],

              // Data Info Footer with Logo
              Container(
                padding: EdgeInsets.all(_responsiveFontSize(context, 8)),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.grey.shade50,
                  borderRadius:
                      BorderRadius.circular(_responsiveFontSize(context, 6)),
                  border: Border.all(
                    color: isDark ? Colors.white10 : Colors.grey.shade200,
                  ),
                ),
                child: Row(
                  children: [
                    // Small Logo
                    Container(
                      width: _responsiveFontSize(context, 24),
                      height: _responsiveFontSize(context, 24),
                      child: Image.asset(
                        'assets/images/catuc_logo.png',
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Center(
                              child: Text(
                                'C',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: _responsiveFontSize(context, 12),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(width: _responsiveFontSize(context, 6)),
                    Expanded(
                      child: Text(
                        'Data loaded from $facultyName',
                        style: TextStyle(
                          fontSize: fontSizeXSmall,
                          color: isDark ? AppColors.darkTextSecondary : Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: _responsiveFontSize(context, 16)),
            ],
          ),
        ),
      ),
    );
  }
}