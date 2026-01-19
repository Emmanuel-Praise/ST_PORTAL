// screens/teacher/teacher_home_schedule.dart
import 'package:catuc/services/auth_service.dart';
import 'package:catuc/teacher/serivices/profile_api_service.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:flutter/material.dart';

class TeacherHomeSchedule extends StatefulWidget {
  const TeacherHomeSchedule({super.key});

  @override
  State<TeacherHomeSchedule> createState() => _TeacherHomeScheduleState();
}

class _TeacherHomeScheduleState extends State<TeacherHomeSchedule> {
  final ProfileApiService _apiService = ProfileApiService();
  final AuthService _authService = AuthService();

  Map<String, dynamic> _weeklySchedule = {};
  Map<String, dynamic> _teacher = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSchedule();
  }

  Future<void> _loadSchedule() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final teacherId = await _authService.getUserIdentifier();
      if (teacherId == null) {
        throw Exception('Please login again');
      }

      final result = await _apiService.getTeacherSchedule(teacherId);

      if (result['success']) {
        final data = result['data'];
        setState(() {
          _weeklySchedule = data['weekly_schedule'] ?? {};
          _teacher = {
            'teacher_id': data['teacher_id'],
            'teacher_name': data['teacher_name'],
          };
        });
      } else {
        setState(() {
          _error = result['error'];
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error: $e';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Widget _buildDaySchedule(String day, List<dynamic> schedule) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Day header
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today,
                      color: AppColors.primaryBlue),
                  const SizedBox(width: 8),
                  Text(
                    day,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const Spacer(),
                  Text(
                      '${schedule.length} class${schedule.length == 1 ? '' : 'es'}'),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Classes
            if (schedule.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child:
                      Text('No classes', style: TextStyle(color: Colors.grey)),
                ),
              )
            else
              Column(
                children: schedule.map((item) {
                  final course = item['course'];
                  return ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(Icons.school, color: Colors.blue),
                    ),
                    title: Text(course['name']?.toString() ?? 'Class'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Time: ${item['time_slot']}'),
                        Text('Room: ${item['hall']}'),
                      ],
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(course['code']?.toString() ?? ''),
                        Text('Level ${course['level']}'),
                      ],
                    ),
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
        appBar: AppBar(title: const Text('Weekly Schedule')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Weekly Schedule')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, color: Colors.red, size: 50),
              const SizedBox(height: 20),
              Text(_error!),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loadSchedule,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday'
    ];
    final totalClasses = _weeklySchedule.values.fold<int>(0, (sum, schedule) {
      if (schedule is List) {
        return sum + schedule.length;
      }
      return sum; // if it's not a List, just keep the sum
    });
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weekly Schedule'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSchedule,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Stats card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      _teacher['teacher_name']?.toString() ?? 'Teacher',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Weekly Schedule Summary',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Text(
                              totalClasses.toString(),
                              style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue),
                            ),
                            const Text('Total Classes'),
                          ],
                        ),
                        Column(
                          children: [
                            Text(
                              days
                                  .where((day) =>
                                      (_weeklySchedule[day] as List?)
                                          ?.isNotEmpty ==
                                      true)
                                  .length
                                  .toString(),
                              style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green),
                            ),
                            const Text('Teaching Days'),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Daily schedule
            ...days.map((day) {
              final schedule = (_weeklySchedule[day] as List?) ?? [];
              return Column(
                children: [
                  _buildDaySchedule(day, schedule),
                  if (day != 'Saturday') const SizedBox(height: 16),
                ],
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
}
