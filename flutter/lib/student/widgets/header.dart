// lib/student/widgets/header.dart - FIXED VERSION
import 'dart:async';
import 'package:catuc/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/services/auth_service.dart';

class Header extends StatefulWidget {
  final String nickname;
  
  const Header({
    super.key,
    this.nickname = 'Student',
  });

  @override
  State<Header> createState() => _HeaderState();
}

class _HeaderState extends State<Header> {
  late NotificationService _notificationService;
  int _notificationCount = 0;
  int _assignmentNotificationCount = 0;
  bool _isLoading = true;
  Timer? _refreshTimer;
  List<Map<String, dynamic>> _assignmentNotifications = [];

  @override
  void initState() {
    super.initState();
    _initializeNotificationService();
  }

  void _initializeNotificationService() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authService = Provider.of<AuthService>(context, listen: false);
      _notificationService = NotificationService(authService);
      _loadNotificationCount();
      // Refresh notifications every 10 seconds
      _refreshTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
        _loadNotificationCount();
      });
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadNotificationCount() async {
    try {
      final response = await _notificationService.getNotifications();
      
      if (mounted) {
        setState(() {
          _notificationCount = response['counts']?['unread'] ?? 0;
          _assignmentNotificationCount = response['counts']?['assignment_notifications'] ?? 0;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading notification count: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadAssignmentNotifications() async {
    try {
      final response = await _notificationService.getAssignmentNotifications();
      if (mounted) {
        setState(() {
          _assignmentNotifications = List<Map<String, dynamic>>.from(response['assignments'] ?? []);
        });
      }
    } catch (e) {
      print('Error loading assignment notifications: $e');
    }
  }

  void _showNotificationsPopup(BuildContext context) {
    // Load assignment notifications first
    _loadAssignmentNotifications().then((_) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) {
          return NotificationsPopup(
            notificationService: _notificationService,
            assignmentNotifications: _assignmentNotifications,
            onNotificationTapped: (notification) {
              Navigator.pop(context);
              _handleNotificationTap(notification);
            },
            onMarkAllRead: () {
              _loadNotificationCount();
            },
          );
        },
      );
    });
  }

  void _handleNotificationTap(Map<String, dynamic> notification) async {
    // Mark notification as read
    if (notification['notification_id'] != null) {
      await _notificationService.markNotificationRead(notification['notification_id']);
      await _loadNotificationCount();
    }
    
    // If it's an assignment notification, show assignment details
    if (notification['notification_type']?.contains('assignment') == true) {
      _showAssignmentDetails(notification);
    }
  }

  void _showAssignmentDetails(Map<String, dynamic> notification) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return AssignmentNotificationDialog(
          notification: notification,
          notificationService: _notificationService,
          onMarkCompleted: (assignmentId) async {
            Navigator.pop(context);
            await _notificationService.markAssignmentCompleted(assignmentId);
            await _loadNotificationCount();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Assignment marked as completed'),
                backgroundColor: Colors.green,
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'Hello, ${widget.nickname}!',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Catuc ST Portal',
              style: textTheme.bodyMedium?.copyWith(
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
          ],
        ),

        /// Notification button with badge
        Stack(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.primaryBlue.withOpacity(0.12),
              child: IconButton(
                icon: Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.primaryBlue,
                  size: 24,
                ),
                onPressed: () => _showNotificationsPopup(context),
              ),
            ),
            if (_assignmentNotificationCount > 0 && !_isLoading)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? Colors.grey[900]! : Colors.white,
                      width: 2,
                    ),
                  ),
                  child: Text(
                    _assignmentNotificationCount > 99 ? '99+' : '$_assignmentNotificationCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            if (_isLoading)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? Colors.grey[900]! : Colors.white,
                      width: 2,
                    ),
                  ),
                  child: const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class NotificationsPopup extends StatefulWidget {
  final NotificationService notificationService;
  final List<Map<String, dynamic>> assignmentNotifications;
  final Function(Map<String, dynamic>) onNotificationTapped;
  final VoidCallback onMarkAllRead;

  const NotificationsPopup({
    super.key,
    required this.notificationService,
    required this.assignmentNotifications,
    required this.onNotificationTapped,
    required this.onMarkAllRead,
  });

  @override
  State<NotificationsPopup> createState() => _NotificationsPopupState();
}

class _NotificationsPopupState extends State<NotificationsPopup> {
  List<Map<String, dynamic>> _allNotifications = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAllNotifications();
  }

  Future<void> _loadAllNotifications() async {
    try {
      final response = await widget.notificationService.getNotifications();
      
      setState(() {
        _allNotifications = List<Map<String, dynamic>>.from(response['notifications'] ?? []);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _handleMarkAllRead() async {
    try {
      await widget.notificationService.markAllNotificationsRead();
      widget.onMarkAllRead();
      _loadAllNotifications();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Notifications',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (_allNotifications.isNotEmpty)
                      TextButton(
                        onPressed: _handleMarkAllRead,
                        child: const Text('Mark all read'),
                      ),
                  ],
                ),
              ),
              
              // Assignment notifications section
              if (widget.assignmentNotifications.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.assignment,
                        size: 16,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Assignments (${widget.assignmentNotifications.length})',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                ...widget.assignmentNotifications.map((assignment) {
                  return AssignmentNotificationItem(
                    assignment: assignment,
                    onTap: () => widget.onNotificationTapped(assignment),
                  );
                }).toList(),
                const Divider(height: 1),
              ],
              
              // All notifications list
              Expanded(
                child: _isLoading
                    ? Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryBlue,
                        ),
                      )
                    : _error != null
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 60,
                                  color: AppColors.primaryBlue,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Failed to load notifications',
                                  style: textTheme.titleMedium,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _error!,
                                  style: textTheme.bodyMedium,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 24),
                                ElevatedButton(
                                  onPressed: _loadAllNotifications,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          )
                        : _allNotifications.isEmpty && widget.assignmentNotifications.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.notifications_off,
                                      size: 80,
                                      color: AppColors.primaryBlue.withOpacity(0.3),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No notifications',
                                      style: textTheme.titleMedium?.copyWith(
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'You\'re all caught up!',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                controller: scrollController,
                                padding: const EdgeInsets.only(bottom: 20),
                                itemCount: _allNotifications.length,
                                itemBuilder: (context, index) {
                                  final notification = _allNotifications[index];
                                  return NotificationItem(
                                    notification: notification,
                                    onTap: () => widget.onNotificationTapped(notification),
                                    onDelete: () async {
                                      await widget.notificationService.deleteNotification(notification['id']);
                                      _loadAllNotifications();
                                    },
                                  );
                                },
                              ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AssignmentNotificationItem extends StatelessWidget {
  final Map<String, dynamic> assignment;
  final VoidCallback onTap;

  const AssignmentNotificationItem({
    super.key,
    required this.assignment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isOverdue = assignment['is_overdue'] ?? false;
    final daysLeft = assignment['days_left'] ?? 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isOverdue
            ? Colors.red.withOpacity(0.1)
            : Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOverdue
              ? Colors.red.withOpacity(0.3)
              : Colors.orange.withOpacity(0.3),
        ),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isOverdue ? Colors.red : Colors.orange,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.assignment,
            color: Colors.white,
            size: 20,
          ),
        ),
        title: Text(
          assignment['title'] ?? 'Assignment',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${assignment['course_code']} - ${assignment['course_name']}',
              style: const TextStyle(fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  isOverdue ? Icons.warning : Icons.schedule,
                  size: 12,
                  color: isOverdue ? Colors.red : Colors.orange,
                ),
                const SizedBox(width: 4),
                Text(
                  isOverdue
                      ? 'OVERDUE'
                      : daysLeft > 0
                          ? '$daysLeft days left'
                          : 'Due today',
                  style: TextStyle(
                    fontSize: 10,
                    color: isOverdue ? Colors.red : Colors.orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.arrow_forward_ios, size: 16),
          onPressed: onTap,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }
}

class NotificationItem extends StatelessWidget {
  final Map<String, dynamic> notification;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const NotificationItem({
    super.key,
    required this.notification,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRead = notification['is_read'] == true;
    final notificationType = notification['type'] ?? 'system';
    
    Color? getColorForType(String type) {
      switch (type) {
        case 'assignment_new':
        case 'assignment_due':
          return Colors.orange;
        case 'assignment_graded':
          return Colors.green;
        case 'announcement':
          return Colors.blue;
        case 'event':
          return Colors.purple;
        default:
          return Colors.grey;
      }
    }

    IconData getIconForType(String type) {
      switch (type) {
        case 'assignment_new':
        case 'assignment_due':
        case 'assignment_graded':
          return Icons.assignment;
        case 'announcement':
          return Icons.announcement;
        case 'event':
          return Icons.event;
        default:
          return Icons.notifications;
      }
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.grey[100],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRead
              ? Colors.transparent
              : getColorForType(notificationType)!.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: getColorForType(notificationType)!.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            getIconForType(notificationType),
            color: getColorForType(notificationType),
            size: 20,
          ),
        ),
        title: Text(
          notification['title'] ?? 'Notification',
          style: TextStyle(
            fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
            fontSize: 14,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              notification['message'] ?? '',
              style: const TextStyle(fontSize: 12),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              notification['created_at_relative'] ?? '',
              style: TextStyle(
                fontSize: 10,
                color: isDark ? Colors.white60 : Colors.black45,
              ),
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.close, size: 18),
          onPressed: onDelete,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
    );
  }
}

class AssignmentNotificationDialog extends StatefulWidget {
  final Map<String, dynamic> notification;
  final NotificationService notificationService;
  final Function(int) onMarkCompleted;

  const AssignmentNotificationDialog({
    super.key,
    required this.notification,
    required this.notificationService,
    required this.onMarkCompleted,
  });

  @override
  State<AssignmentNotificationDialog> createState() => _AssignmentNotificationDialogState();
}

class _AssignmentNotificationDialogState extends State<AssignmentNotificationDialog> {
  bool _isMarkingCompleted = false;
  bool _isCompleted = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    
    final courseCode = widget.notification['course_code'] ?? 'N/A';
    final courseName = widget.notification['course_name'] ?? 'Unknown Course';
    final title = widget.notification['title'] ?? 'Assignment';
    final dueDate = widget.notification['due_date'] ?? '';
    final daysLeft = widget.notification['days_left'] ?? 0;
    final isOverdue = widget.notification['is_overdue'] ?? false;
    final totalPoints = widget.notification['total_points'] ?? 100;
    final assignmentId = widget.notification['assignment_id'];
    final teacherName = widget.notification['teacher_name'] ?? 'Teacher';

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.8,
      builder: (context, scrollController) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[400]!,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              
              // Assignment header
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.assignment,
                      color: Colors.orange,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          courseCode,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          courseName,
                          style: textTheme.bodyMedium?.copyWith(
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                        Text(
                          'By: $teacherName',
                          style: textTheme.bodySmall?.copyWith(
                            color: isDark ? Colors.white60 : Colors.black45,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Assignment title
              Text(
                title,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Due date info
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isOverdue
                      ? Colors.red.withOpacity(0.1)
                      : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isOverdue
                        ? Colors.red.withOpacity(0.3)
                        : Colors.orange.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isOverdue ? Icons.warning : Icons.schedule,
                      color: isOverdue ? Colors.red : Colors.orange,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isOverdue ? 'OVERDUE' : 'Due Date',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isOverdue ? Colors.red : Colors.orange,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            dueDate,
                            style: textTheme.bodyMedium,
                          ),
                          if (!isOverdue && daysLeft > 0)
                            Text(
                              '$daysLeft days left',
                              style: textTheme.bodySmall?.copyWith(
                                color: isDark ? Colors.white60 : Colors.black45,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Points info
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.blue.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.assessment,
                      color: Colors.blue,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Points',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            '$totalPoints points',
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const Spacer(),
              
              // Mark as completed checkbox
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.green.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Checkbox(
                      value: _isCompleted,
                      onChanged: _isMarkingCompleted
                          ? null
                          : (value) async {
                              if (value == true && assignmentId != null) {
                                setState(() {
                                  _isMarkingCompleted = true;
                                });
                                
                                try {
                                  await widget.onMarkCompleted(assignmentId);
                                  setState(() {
                                    _isCompleted = true;
                                  });
                                } finally {
                                  setState(() {
                                    _isMarkingCompleted = false;
                                  });
                                }
                              }
                            },
                      activeColor: Colors.green,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mark as Completed',
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Tick this to remove assignment from notifications',
                            style: textTheme.bodySmall?.copyWith(
                              color: isDark ? Colors.white60 : Colors.black45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_isMarkingCompleted)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      ),
                  ],
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        // TODO: Navigate to assignment submission page
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      child: const Text('View Assignment'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        // TODO: Navigate to submit assignment
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('Submit Now'),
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
}