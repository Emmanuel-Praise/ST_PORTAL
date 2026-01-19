import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/teacher/serivices/api_service.dart';

class CreateActivityScreen extends StatefulWidget {
  final String teacherId;
  final VoidCallback? onActivityCreated;

  const CreateActivityScreen({
    super.key,
    required this.teacherId,
    this.onActivityCreated,
  });

  @override
  State<CreateActivityScreen> createState() => _CreateActivityScreenState();
}

class _CreateActivityScreenState extends State<CreateActivityScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _venueController = TextEditingController();
  final TextEditingController _goalController = TextEditingController();
  final TextEditingController _startTimeController = TextEditingController();
  final TextEditingController _endTimeController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  String _selectedActivityType = 'sports';
  String _selectedDay = 'monday';
  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  final List<Map<String, dynamic>> _activityTypes = [
    {'value': 'sports', 'label': 'Sports', 'icon': Icons.sports_soccer},
    {'value': 'club', 'label': 'Club', 'icon': Icons.group},
    {'value': 'event', 'label': 'Event', 'icon': Icons.event},
  ];

  final List<Map<String, dynamic>> _days = [
    {'value': 'monday', 'label': 'Monday'},
    {'value': 'tuesday', 'label': 'Tuesday'},
    {'value': 'wednesday', 'label': 'Wednesday'},
    {'value': 'thursday', 'label': 'Thursday'},
    {'value': 'friday', 'label': 'Friday'},
    {'value': 'saturday', 'label': 'Saturday'},
  ];

  @override
  void initState() {
    super.initState();
    // Set default times
    _startTimeController.text = '14:00';
    _endTimeController.text = '16:00';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('Create Activity'),
        actions: [
          if (_isLoading)
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Activity Type Selection
              Text(
                'Activity Type',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _activityTypes.map((type) {
                  final isSelected = _selectedActivityType == type['value'];
                  return ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(type['icon'], size: 16),
                        SizedBox(width: 6),
                        Text(type['label']),
                      ],
                    ),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedActivityType = type['value'];
                      });
                    },
                    selectedColor:
                        _getActivityColor(type['value']).withOpacity(0.2),
                    backgroundColor:
                        isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? _getActivityColor(type['value'])
                          : (isDark ? Colors.white : Colors.black87),
                    ),
                  );
                }).toList(),
              ),
              SizedBox(height: 20),

              // Title
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Activity Title',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.title),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter activity title';
                  }
                  return null;
                },
                maxLength: 100,
              ),
              SizedBox(height: 16),

              // Description
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter description';
                  }
                  return null;
                },
                maxLines: 3,
              ),
              SizedBox(height: 16),

              // Day and Time Row
              Row(
                children: [
                  // Day Selection
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Day',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                        SizedBox(height: 4),
                        DropdownButtonFormField<String>(
                          value: _selectedDay,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 14),
                          ),
                          items: _days.map<DropdownMenuItem<String>>((day) {
                            return DropdownMenuItem<String>(
                              value: day['value'] as String,
                              child: Text(
                                day['label'] as String,
                                style: const TextStyle(
                                  fontSize: 14,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedDay = value!;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 16),

                  // Start Time
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Start Time',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                        SizedBox(height: 4),
                        TextFormField(
                          controller: _startTimeController,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(),
                            hintText: 'HH:MM',
                            prefixIcon: Icon(Icons.schedule),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Enter start time';
                            }
                            // Simple time validation
                            final timeRegex =
                                RegExp(r'^([01]?[0-9]|2[0-3]):[0-5][0-9]$');
                            if (!timeRegex.hasMatch(value)) {
                              return 'Use HH:MM format';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 16),

                  // End Time
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'End Time',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                        SizedBox(height: 4),
                        TextFormField(
                          controller: _endTimeController,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(),
                            hintText: 'HH:MM',
                            prefixIcon: Icon(Icons.schedule),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Enter end time';
                            }
                            // Simple time validation
                            final timeRegex =
                                RegExp(r'^([01]?[0-9]|2[0-3]):[0-5][0-9]$');
                            if (!timeRegex.hasMatch(value)) {
                              return 'Use HH:MM format';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),

              // Venue
              TextFormField(
                controller: _venueController,
                decoration: InputDecoration(
                  labelText: 'Venue/Location',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.place),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter venue';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),

              // Goal (Optional)
              TextFormField(
                controller: _goalController,
                decoration: InputDecoration(
                  labelText: 'Goal/Objective (Optional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.flag),
                ),
                maxLines: 2,
              ),
              SizedBox(height: 24),

              // Create Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _createActivity,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _getActivityColor(_selectedActivityType),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Create Activity',
                              style: TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getActivityColor(String activityType) {
    switch (activityType) {
      case 'sports':
        return Colors.green;
      case 'club':
        return Colors.blue;
      case 'event':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  Future<void> _createActivity() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Format times to HH:MM (24-hour format)
      String formatTime(String time) {
        // Remove any AM/PM and whitespace
        time = time.trim().toUpperCase();
        if (time.contains('AM') || time.contains('PM')) {
          // Convert 12-hour to 24-hour format
          final parts = time.split(':');
          if (parts.length == 2) {
            int hour = int.parse(parts[0]);
            final minutePart = parts[1].split(' ')[0];
            int minute = int.parse(minutePart);

            if (time.contains('PM') && hour < 12) hour += 12;
            if (time.contains('AM') && hour == 12) hour = 0;

            return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
          }
        }
        return time; // Return as-is if already in 24-hour format
      }

      final data = {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'activity_type': _selectedActivityType,
        'day_of_week': _selectedDay,
        'start_time': formatTime(_startTimeController.text.trim()),
        'end_time': formatTime(_endTimeController.text.trim()),
        'venue': _venueController.text.trim(),
        'goal': _goalController.text.trim(),
      };

      print('📤 Creating activity: $data');

      final response = await _apiService.post(
        'teachers/activities/${widget.teacherId}/create-api/',
        data,
      );

      print('📥 Response: ${response['success']}');

      if (response['success'] == true) {
        // Success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Activity created successfully!'),
            backgroundColor: const Color.fromARGB(255, 113, 196, 252),
            duration: Duration(seconds: 2),
          ),
        );

        // Callback to refresh parent
        if (widget.onActivityCreated != null) {
          widget.onActivityCreated!();
        }

        // Navigate back
        Navigator.pop(context);
      } else {
        // Error
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['error'] ?? 'Failed to create activity'),
            backgroundColor: const Color.fromARGB(255, 224, 224, 224),
            duration: Duration(seconds: 3),
          ),
        );
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ Error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connection error: $e'),
          backgroundColor: const Color.fromARGB(255, 224, 224, 224),
          duration: Duration(seconds: 3),
        ),
      );
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _venueController.dispose();
    _goalController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
    super.dispose();
  }
}
