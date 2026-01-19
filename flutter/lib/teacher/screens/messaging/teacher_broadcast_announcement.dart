import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';

class TeacherBroadcastAnnouncement extends StatefulWidget {
  const TeacherBroadcastAnnouncement({super.key});

  @override
  State<TeacherBroadcastAnnouncement> createState() =>
      _TeacherBroadcastAnnouncementState();
}

class _TeacherBroadcastAnnouncementState
    extends State<TeacherBroadcastAnnouncement> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  
  final List<Map<String, dynamic>> _allCourses = [
    {
      'id': '1',
      'name': 'Introduction to Programming',
      'code': 'CS101',
      'studentCount': 45,
      'isSelected': true,
    },
    {
      'id': '2',
      'name': 'Data Structures',
      'code': 'CS201',
      'studentCount': 38,
      'isSelected': true,
    },
    {
      'id': '3',
      'name': 'Calculus I',
      'code': 'MATH101',
      'studentCount': 60,
      'isSelected': false,
    },
    {
      'id': '4',
      'name': 'Database Systems',
      'code': 'CS301',
      'studentCount': 32,
      'isSelected': false,
    },
    {
      'id': '5',
      'name': 'Computer Networks',
      'code': 'CS401',
      'studentCount': 28,
      'isSelected': false,
    },
  ];
  
  bool _pinAnnouncement = true;
  bool _scheduleForLater = false;
  DateTime? _scheduledDate;
  TimeOfDay? _scheduledTime;
  
  String _selectedAudience = 'selected'; // 'selected', 'all', 'custom'
  int _totalRecipients = 0;

  @override
  void initState() {
    super.initState();
    _updateRecipientCount();
  }

  void _updateRecipientCount() {
    int count = 0;
    
    if (_selectedAudience == 'selected') {
      for (var course in _allCourses) {
        if (course['isSelected']) {
          // count += course['studentCount'];
        }
      }
    } else if (_selectedAudience == 'all') {
      // for (var course in _allCourses) {
      //   // count += course['studentCount'];
      // }
    }
    
    setState(() {
      _totalRecipients = count;
    });
  }

  void _toggleCourseSelection(int index) {
    setState(() {
      _allCourses[index]['isSelected'] = !_allCourses[index]['isSelected'];
      _updateRecipientCount();
    });
  }

  void _selectAllCourses(bool select) {
    setState(() {
      for (var course in _allCourses) {
        course['isSelected'] = select;
      }
      _updateRecipientCount();
    });
  }

  void _selectAudience(String audience) {
    setState(() {
      _selectedAudience = audience;
      _updateRecipientCount();
    });
  }

  Future<void> _selectScheduleDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _scheduledDate = picked;
      });
    }
  }

  Future<void> _selectScheduleTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _scheduledTime = picked;
      });
    }
  }

  void _sendAnnouncement() {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter announcement title'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter announcement message'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_totalRecipients == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one course'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_scheduleForLater && (_scheduledDate == null || _scheduledTime == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select date and time for scheduled announcement'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // In real app, send announcement to backend
    final action = _scheduleForLater ? 'scheduled' : 'sent';
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Announcement $action to $_totalRecipients students!'),
        backgroundColor: Colors.green,
      ),
    );
    
    Navigator.pop(context);
  }

  void _showPreview() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Announcement Preview'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.announcement,
                          size: 20,
                          color: Colors.orange[700],
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'ANNOUNCEMENT',
                          style: TextStyle(
                            color: Colors.orange,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                        if (_pinAnnouncement) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.push_pin,
                            size: 14,
                            color: Colors.orange[700],
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _titleController.text.isNotEmpty
                          ? _titleController.text
                          : '[Announcement Title]',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _messageController.text.isNotEmpty
                          ? _messageController.text
                          : '[Announcement message will appear here...]',
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    const Row(
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: Colors.orange,
                          child: Icon(
                            Icons.person,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Dr. Elizabeth Parker',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Spacer(),
                        Text(
                          'Now',
                          style: TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Recipients:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              ..._allCourses.where((course) {
                if (_selectedAudience == 'all') return true;
                if (_selectedAudience == 'selected') return course['isSelected'];
                return false;
              }).map((course) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• ${course['name']} (${course['code']}) - ${course['studentCount']} students',
                    style: const TextStyle(fontSize: 12),
                  ),
                );
              }),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildCourseCard(Map<String, dynamic> course, int index) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = course['isSelected'];

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isDark ? AppColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? Colors.orange : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: () => _toggleCourseSelection(index),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Selection Indicator
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.orange : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected ? Colors.orange : Colors.grey[400]!,
                  ),
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check,
                        size: 16,
                        color: Colors.white,
                      )
                    : null,
              ),
              
              const SizedBox(width: 16),
              
              // Course Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course['name'],
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            course['code'],
                            style: TextStyle(
                              color: Colors.green[700],
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(
                          Icons.people_outline,
                          size: 14,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${course['studentCount']} students',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Status Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.orange.withOpacity(0.1)
                      : Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isSelected ? 'Selected' : 'Not Selected',
                  style: TextStyle(
                    color: isSelected ? Colors.orange : Colors.grey[700],
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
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

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text(
          'Broadcast Announcement',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.remove_red_eye),
            onPressed: _showPreview,
            tooltip: 'Preview',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stats Card
            Card(
              color: Colors.orange.withOpacity(0.05),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.orange.withOpacity(0.1)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildStatItem(
                          icon: Icons.school,
                          value: _allCourses.length.toString(),
                          label: 'Courses',
                          color: Colors.orange,
                        ),
                        _buildStatItem(
                          icon: Icons.people,
                          value: _totalRecipients.toString(),
                          label: 'Recipients',
                          color: Colors.green,
                        ),
                        _buildStatItem(
                          icon: Icons.announcement,
                          value: _allCourses
                              .where((course) => course['isSelected'])
                              .length
                              .toString(),
                          label: 'Selected',
                          color: Colors.blue,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Announcement Details
            Card(
              color: isDark ? AppColors.darkSurface : Colors.white,
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ANNOUNCEMENT DETAILS',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Title
                    TextField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Announcement Title',
                        hintText: 'e.g., Important Update, Assignment Deadline',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.title),
                      ),
                      maxLength: 100,
                    ),
                    const SizedBox(height: 16),
                    
                    // Message
                    TextField(
                      controller: _messageController,
                      maxLines: 5,
                      decoration: InputDecoration(
                        labelText: 'Announcement Message',
                        hintText: 'Type your announcement here...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Options
                    SwitchListTile(
                      title: const Text('Pin Announcement'),
                      subtitle: const Text('Pin this announcement to the top of chat'),
                      value: _pinAnnouncement,
                      onChanged: (value) {
                        setState(() {
                          _pinAnnouncement = value;
                        });
                      },
                      activeThumbColor: Colors.orange,
                    ),
                    
                    SwitchListTile(
                      title: const Text('Schedule for Later'),
                      subtitle: const Text('Schedule announcement to be sent later'),
                      value: _scheduleForLater,
                      onChanged: (value) {
                        setState(() {
                          _scheduleForLater = value;
                        });
                      },
                      activeThumbColor: Colors.orange,
                    ),
                    
                    if (_scheduleForLater) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Card(
                              child: ListTile(
                                leading: const Icon(Icons.calendar_today),
                                title: const Text('Date'),
                                subtitle: Text(
                                  _scheduledDate == null
                                      ? 'Select date'
                                      : '${_scheduledDate!.day}/${_scheduledDate!.month}/${_scheduledDate!.year}',
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: _selectScheduleDate,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Card(
                              child: ListTile(
                                leading: const Icon(Icons.access_time),
                                title: const Text('Time'),
                                subtitle: Text(
                                  _scheduledTime == null
                                      ? 'Select time'
                                      : _scheduledTime!.format(context),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: _selectScheduleTime,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Audience Selection
            Card(
              color: isDark ? AppColors.darkSurface : Colors.white,
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SELECT AUDIENCE',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Audience Options
                    Row(
                      children: [
                        Expanded(
                          child: _buildAudienceOption(
                            title: 'Selected Courses',
                            subtitle: 'Only selected courses',
                            icon: Icons.check_circle,
                            isSelected: _selectedAudience == 'selected',
                            onTap: () => _selectAudience('selected'),
                            color: Colors.orange,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildAudienceOption(
                            title: 'All Courses',
                            subtitle: 'All your courses',
                            icon: Icons.all_inclusive,
                            isSelected: _selectedAudience == 'all',
                            onTap: () => _selectAudience('all'),
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Course List Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'COURSES',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                            color: Colors.grey,
                          ),
                        ),
                        Row(
                          children: [
                            TextButton(
                              onPressed: () => _selectAllCourses(true),
                              child: const Text('Select All'),
                            ),
                            TextButton(
                              onPressed: () => _selectAllCourses(false),
                              child: const Text('Clear All'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Course List
                    ..._allCourses.asMap().entries.map((entry) {
                      return _buildCourseCard(entry.value, entry.key);
                    }),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 30),
            
            // Send Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _sendAnnouncement,
                icon: Icon(
                  _scheduleForLater ? Icons.schedule : Icons.send,
                ),
                label: Text(
                  _scheduleForLater ? 'Schedule Announcement' : 'Send Announcement',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 3,
                ),
              ),
            ),
            
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem({required IconData icon, required String value, required String label, required Color color}) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildAudienceOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Card(
      color: isSelected ? color.withOpacity(0.1) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? color : Colors.grey[300]!,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(
                icon,
                size: 32,
                color: isSelected ? color : Colors.grey[400],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: isSelected ? color : Colors.grey[700],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}