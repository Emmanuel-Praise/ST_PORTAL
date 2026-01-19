import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';

class TeacherCreateRoom extends StatefulWidget {
  final String? courseId;
  final String? courseCode;

  const TeacherCreateRoom({
    super.key,
    this.courseId,
    this.courseCode,
  });

  @override
  State<TeacherCreateRoom> createState() => _TeacherCreateRoomState();
}

class _TeacherCreateRoomState extends State<TeacherCreateRoom> {
  final TextEditingController _roomNameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  
  String _selectedRoomType = 'Office Hours';
  bool _requiresApproval = true;
  bool _isTemporary = false;
  DateTime? _expiryDate;
  String _generatedCode = 'ROOM-8921';
  
  final List<String> _roomTypes = [
    'Office Hours',
    'Study Session',
    'Q&A Session',
    'Project Discussion',
    'Exam Review',
    'General Discussion',
  ];

  @override
  void initState() {
    super.initState();
    _generateRoomCode();
  }

  void _generateRoomCode() {
    // Generate a random room code
    final random = DateTime.now().millisecondsSinceEpoch % 10000;
    setState(() {
      _generatedCode = 'ROOM-${random.toString().padLeft(4, '0')}';
    });
  }

  void _selectExpiryDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _expiryDate = picked;
      });
    }
  }

  void _createRoom() {
    if (_roomNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a room name'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // In real app, create room in backend
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Room "${_roomNameController.text}" created successfully!'),
        backgroundColor: Colors.green,
      ),
    );
    
    Navigator.pop(context, {
      'name': _roomNameController.text,
      'code': _generatedCode,
      'type': _selectedRoomType,
    });
  }

  Widget _buildRoomTypeChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _roomTypes.map((type) {
        final isSelected = type == _selectedRoomType;
        
        return ChoiceChip(
          label: Text(type),
          selected: isSelected,
          onSelected: (selected) {
            setState(() {
              _selectedRoomType = type;
            });
          },
          selectedColor: AppColors.primaryBlue,
          backgroundColor: Colors.grey[100],
          labelStyle: TextStyle(
            color: isSelected ? Colors.white : Colors.grey[700],
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text(
          'Create Room',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'Create a Join-by-Code Room',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).textTheme.headlineSmall?.color,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create temporary rooms for specific purposes like office hours or study sessions.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).textTheme.bodyMedium?.color,
                  ),
            ),
            const SizedBox(height: 30),

            // Room Code Preview
            Card(
              color: isDark ? AppColors.darkSurface : Colors.white,
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text(
                      'ROOM CODE',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.purple.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.purple.withOpacity(0.3)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _generatedCode,
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 3,
                              color: Colors.purple,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Students will use this code to join the room',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _generateRoomCode,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Generate New Code'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              // Copy to clipboard
                            },
                            icon: const Icon(Icons.content_copy),
                            label: const Text('Copy Code'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.purple,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Room Details
            Card(
              color: isDark ? AppColors.darkSurface : Colors.white,
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ROOM DETAILS',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Room Name
                    TextField(
                      controller: _roomNameController,
                      decoration: InputDecoration(
                        labelText: 'Room Name',
                        hintText: 'e.g., Monday Office Hours, Exam Review Session',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.meeting_room),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Description
                    TextField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Description (Optional)',
                        hintText: 'Describe the purpose of this room...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Room Type
                    const Text(
                      'Room Type',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildRoomTypeChips(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Room Settings
            Card(
              color: isDark ? AppColors.darkSurface : Colors.white,
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ROOM SETTINGS',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Approval Required
                    SwitchListTile(
                      title: const Text('Require Approval to Join'),
                      subtitle: const Text('Approve each student before they can join'),
                      value: _requiresApproval,
                      onChanged: (value) {
                        setState(() {
                          _requiresApproval = value;
                        });
                      },
                      activeThumbColor: AppColors.primaryBlue,
                    ),
                    
                    // Temporary Room
                    SwitchListTile(
                      title: const Text('Temporary Room'),
                      subtitle: const Text('Room will expire after a set date'),
                      value: _isTemporary,
                      onChanged: (value) {
                        setState(() {
                          _isTemporary = value;
                          if (!value) _expiryDate = null;
                        });
                      },
                      activeThumbColor: AppColors.primaryBlue,
                    ),
                    
                    if (_isTemporary) ...[
                      const SizedBox(height: 16),
                      ListTile(
                        leading: const Icon(Icons.calendar_today),
                        title: const Text('Expiry Date'),
                        subtitle: Text(
                          _expiryDate == null
                              ? 'Select date'
                              : '${_expiryDate!.day}/${_expiryDate!.month}/${_expiryDate!.year}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _selectExpiryDate,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Course Link (if any)
            if (widget.courseCode != null)
              Card(
                color: isDark ? AppColors.darkSurface : Colors.white,
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.school,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Linked to Course',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.lightTextPrimary,
                              ),
                            ),
                            Text(
                              widget.courseCode!,
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: true,
                        onChanged: (value) {},
                      ),
                    ],
                  ),
                ),
              ),
            
            if (widget.courseCode != null) const SizedBox(height: 24),

            // Create Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _createRoom,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 3,
                ),
                child: const Text(
                  'Create Room',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}