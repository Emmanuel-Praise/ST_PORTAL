// screens/teacher/teacher_profile_screen.dart - ADD PHOTO UPLOAD
import 'dart:io';
import 'package:catuc/homescreen/login_screen.dart';
import 'package:catuc/services/auth_service.dart';
import 'package:catuc/teacher/screens/profile/teacher_schedule_screen.dart';
import 'package:catuc/teacher/serivices/profile_api_service.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'teacher_edit_profile.dart';

class TeacherProfileScreen extends StatefulWidget {
  const TeacherProfileScreen({super.key});

  @override
  State<TeacherProfileScreen> createState() => _TeacherProfileScreenState();
}

class _TeacherProfileScreenState extends State<TeacherProfileScreen> {
  final ProfileApiService _apiService = ProfileApiService();
  final AuthService _authService = AuthService();
  final ImagePicker _picker = ImagePicker();

  Map<String, dynamic> _teacher = {
    'teacher_id': '',
    'first_name': '',
    'last_name': '',
    'title': '',
    'email': '',
    'phone': '',
    'faculty': '',
    'full_name': '',
  };

  Map<String, dynamic> _profile = {
    'bio': '',
    'office_hours': '',
    'profile_photo': '',
    'qualifications': '',
    'research_interests': '',
  };

  List<dynamic> _courses = [];
  bool _loading = true;
  String? _error;
  bool _uploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final teacherId = await _authService.getUserIdentifier();
      if (teacherId == null || teacherId.isEmpty) {
        throw Exception('Please login again');
      }

      final result = await _apiService.getTeacherProfile(teacherId);

      if (result['success'] && mounted) {
        final data = result['data'];
        setState(() {
          _teacher = {
            'teacher_id': data['teacher']?['teacher_id']?.toString() ?? '',
            'first_name': data['teacher']?['first_name']?.toString() ?? '',
            'last_name': data['teacher']?['last_name']?.toString() ?? '',
            'title': data['teacher']?['title']?.toString() ?? 'Teacher',
            'email': data['teacher']?['email']?.toString() ?? '',
            'phone': data['teacher']?['phone']?.toString() ?? '',
            'faculty':
                data['teacher']?['faculty']?.toString() ?? 'Not assigned',
            'full_name': data['teacher']?['full_name']?.toString() ?? '',
          };

          _profile = {
            'bio': data['profile']?['bio']?.toString() ?? '',
            'office_hours': data['profile']?['office_hours']?.toString() ?? '',
            'profile_photo':
                data['profile']?['profile_photo']?.toString() ?? '',
            'qualifications':
                data['profile']?['qualifications']?.toString() ?? '',
            'research_interests':
                data['profile']?['research_interests']?.toString() ?? '',
          };

          _courses = data['courses'] is List ? List.from(data['courses']) : [];
        });
      } else if (mounted) {
        setState(() {
          _error = result['error']?.toString() ?? 'Failed to load profile';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Error: ${e.toString()}';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _handleLogout() async {
    try {
      // Clear all shared preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      print('✅ Dean logged out successfully');

      // Navigate to LoginScreen
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false, // Remove all routes from stack
      );
    } catch (e) {
      print('❌ Logout error: $e');
      // Even if there's an error, still try to navigate to login
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _uploadPhoto() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (pickedFile != null && mounted) {
      setState(() {
        _uploadingPhoto = true;
      });

      try {
        final teacherId = await _authService.getUserIdentifier();
        if (teacherId != null && teacherId.isNotEmpty) {
          final result = await _apiService.uploadProfilePhoto(
            teacherId,
            pickedFile.path,
          );

          if (result['success'] && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profile photo updated!')),
            );
            await _loadProfile(); // Reload profile
          } else if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed: ${result['error']}')),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _uploadingPhoto = false;
          });
        }
      }
    }
  }

  Widget _buildProfileCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile image with upload button
            Stack(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: AppColors.primaryBlue.withOpacity(0.1),
                  backgroundImage:
                      _profile['profile_photo'].toString().isNotEmpty
                          ? NetworkImage(_profile['profile_photo'].toString())
                          : null,
                  child: _profile['profile_photo'].toString().isEmpty
                      ? Icon(Icons.person,
                          size: 50, color: AppColors.primaryBlue)
                      : null,
                ),
                if (_uploadingPhoto)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.camera_alt,
                          size: 20, color: Colors.white),
                      onPressed: _uploadingPhoto ? null : _uploadPhoto,
                      tooltip: 'Change photo',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Name
            Text(
              '${_teacher['first_name']} ${_teacher['last_name']}',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(
              _teacher['title'].toString(),
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 20),

            // Details
            _buildDetail(
                Icons.school, 'Faculty', _teacher['faculty'].toString()),
            const SizedBox(height: 12),
            _buildDetail(Icons.email, 'Email', _teacher['email'].toString()),
            const SizedBox(height: 12),
            _buildDetail(Icons.phone, 'Phone', _teacher['phone'].toString()),
            const SizedBox(height: 12),
            _buildDetail(Icons.access_time, 'Office Hours',
                _profile['office_hours'].toString()),

            if (_profile['bio'].toString().isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildDetail(
                  Icons.description, 'Bio', _profile['bio'].toString()),
            ],

            const SizedBox(height: 20),

            // Edit button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final teacherId = await _authService.getUserIdentifier();
                  if (teacherId != null && teacherId.isNotEmpty) {
                    final updated = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TeacherEditProfile(
                          teacherId: teacherId,
                          teacher: _teacher,
                          profile: _profile,
                        ),
                      ),
                    );
                    if (updated == true && mounted) {
                      await _loadProfile();
                    }
                  }
                },
                icon: const Icon(Icons.edit, size: 20),
                label: const Text('Edit Profile'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetail(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primaryBlue),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
              const SizedBox(height: 2),
              Text(
                value.isEmpty ? 'Not set' : value,
                style: const TextStyle(fontSize: 14),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyScheduleCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Weekly Schedule',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadProfile,
                  tooltip: 'Refresh',
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text('View your complete weekly timetable'),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const TeacherHomeSchedule()),
                  );
                },
                icon: const Icon(Icons.calendar_view_week),
                label: const Text('View Full Weekly Schedule'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Today's schedule preview
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  // Show today's schedule
                  _showTodaySchedule();
                },
                icon: const Icon(Icons.today),
                label: const Text("Today's Classes"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTodaySchedule() async {
    final teacherId = await _authService.getUserIdentifier();
    if (teacherId == null) return;

    final days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    final today = days[DateTime.now().weekday - 1];

    final result = await _apiService.getTeacherScheduleByDay(teacherId, today);

    if (result['success'] && mounted) {
      final schedule = result['data']['schedule'] ?? [];

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text("Today's Schedule ($today)"),
          content: schedule.isEmpty
              ? const Text('No classes today')
              : SizedBox(
                  width: double.maxFinite,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: schedule.length,
                    itemBuilder: (context, index) {
                      final item = schedule[index];
                      final course = item['course'];
                      return ListTile(
                        leading: const Icon(Icons.schedule, color: Colors.blue),
                        title: Text(course['name']?.toString() ?? 'Class'),
                        subtitle:
                            Text('${item['time_slot']} • ${item['hall']}'),
                        trailing: Text(course['code']?.toString() ?? ''),
                      );
                    },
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
  }

  Widget _buildCoursesCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'My Courses',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Chip(
                  label: Text('${_courses.length}'),
                  backgroundColor: AppColors.primaryBlue.withOpacity(0.1),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_courses.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No courses assigned',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
            else
              Column(
                children: _courses.map((course) {
                  return ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.school, color: AppColors.primaryBlue),
                    ),
                    title: Text(
                      course['code']?.toString() ?? 'Course',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(course['name']?.toString() ?? ''),
                    trailing:
                        Text('${course['credits']?.toString() ?? '0'} cr'),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('My Profile'),
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('My Profile'),
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 50),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loadProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadProfile,
            color: Colors.white,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildProfileCard(),
            const SizedBox(height: 16),
            _buildWeeklyScheduleCard(),
            const SizedBox(height: 16),
            _buildCoursesCard(),
            const SizedBox(height: 16),

            // Logout button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Logout'),
                      content: const Text('Are you sure you want to logout?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            Navigator.pop(context);
                            _handleLogout();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Logout'),
                        ),
                      ],
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'Logout',
                  style: TextStyle(color: Colors.red, fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
