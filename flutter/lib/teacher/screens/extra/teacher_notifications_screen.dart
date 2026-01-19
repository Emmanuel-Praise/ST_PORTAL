import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/teacher/serivices/api_service.dart';

class TeacherNotificationsScreen extends StatefulWidget {
  final String teacherId;
  
  const TeacherNotificationsScreen({super.key, required this.teacherId});

  @override
  State<TeacherNotificationsScreen> createState() => _TeacherNotificationsScreenState();
}

class _TeacherNotificationsScreenState extends State<TeacherNotificationsScreen> {
  late ApiService _apiService;
  List<dynamic> _notifications = [];
  bool _isLoading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _apiService = ApiService();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final response = await _apiService.getTeacherNotifications(widget.teacherId);
      
      if (response['success'] == true) {
        setState(() {
          _notifications = response['data']['notifications'] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['error'] ?? 'Failed to load notifications';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Connection error: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Notifications'),
        actions: [
          if (_notifications.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${_notifications.length}',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _error.isNotEmpty
              ? Center(child: Text(_error))
              : _notifications.isEmpty
                  ? Center(child: Text('No notifications'))
                  : ListView.builder(
                      itemCount: _notifications.length,
                      itemBuilder: (context, index) {
                        final notification = _notifications[index];
                        return _buildNotificationCard(notification);
                      },
                    ),
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> notification) {
    return Card(
      margin: EdgeInsets.all(8),
      child: ListTile(
        leading: Icon(Icons.notifications, color: Colors.blue),
        title: Text(notification['title'] ?? 'No title'),
        subtitle: Text(notification['message'] ?? 'No message'),
        trailing: Text(notification['time'] ?? ''),
        onTap: () {
          // Handle notification tap
        },
      ),
    );
  }
}