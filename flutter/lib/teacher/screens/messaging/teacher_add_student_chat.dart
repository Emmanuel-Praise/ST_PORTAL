import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';

class TeacherAddStudentChat extends StatefulWidget {
  const TeacherAddStudentChat({super.key});

  @override
  State<TeacherAddStudentChat> createState() => _TeacherAddStudentChatState();
}

class _TeacherAddStudentChatState extends State<TeacherAddStudentChat> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  
  // Dummy student data
  final List<Map<String, dynamic>> _allStudents = [
    {
      'id': '1',
      'name': 'Sarah Johnson',
      'matric': 'MAT1234',
      'courses': ['CS101', 'CS201'],
      'hasExistingChat': true,
    },
    {
      'id': '2',
      'name': 'Michael Chen',
      'matric': 'MAT2345',
      'courses': ['CS101', 'MATH101'],
      'hasExistingChat': false,
    },
    {
      'id': '3',
      'name': 'Emma Wilson',
      'matric': 'MAT3456',
      'courses': ['CS101', 'PHY101'],
      'hasExistingChat': true,
    },
    {
      'id': '4',
      'name': 'David Brown',
      'matric': 'MAT4567',
      'courses': ['CS201', 'MATH101'],
      'hasExistingChat': false,
    },
    {
      'id': '5',
      'name': 'Lisa Anderson',
      'matric': 'MAT5578',
      'courses': ['CS101', 'CS301'],
      'hasExistingChat': true,
    },
    {
      'id': '6',
      'name': 'James Taylor',
      'matric': 'MAT6789',
      'courses': ['CS201', 'PHY101'],
      'hasExistingChat': false,
    },
    {
      'id': '7',
      'name': 'Robert Miller',
      'matric': 'MAT7890',
      'courses': ['CS101', 'CS201', 'MATH101'],
      'hasExistingChat': false,
    },
    {
      'id': '8',
      'name': 'Jennifer Davis',
      'matric': 'MAT8901',
      'courses': ['CS301', 'PHY101'],
      'hasExistingChat': true,
    },
  ];
  
  final List<Map<String, dynamic>> _selectedStudents = [];

  List<Map<String, dynamic>> get _filteredStudents {
    if (_searchQuery.isEmpty) return _allStudents;
    
    return _allStudents.where((student) {
      final name = student['name'].toString().toLowerCase();
      final matric = student['matric'].toString().toLowerCase();
      final query = _searchQuery.toLowerCase();
      
      return name.contains(query) || matric.contains(query);
    }).toList();
  }

  void _toggleStudentSelection(Map<String, dynamic> student) {
    setState(() {
      final isSelected = _selectedStudents.any((s) => s['id'] == student['id']);
      
      if (isSelected) {
        _selectedStudents.removeWhere((s) => s['id'] == student['id']);
      } else {
        _selectedStudents.add(student);
      }
    });
  }

  void _createChats() {
    if (_selectedStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one student'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // In real app, create chats in backend
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Created ${_selectedStudents.length} chat${_selectedStudents.length > 1 ? 's' : ''}'),
        backgroundColor: Colors.green,
      ),
    );
    
    Navigator.pop(context);
  }

  void _startGroupChat() {
    if (_selectedStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one student'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Group Chat'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: 'Group Name',
                hintText: 'e.g., Project Group, Study Team',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Creating group with ${_selectedStudents.length} student${_selectedStudents.length > 1 ? 's' : ''}',
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
              // Create group
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Create Group'),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentCard(Map<String, dynamic> student) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = _selectedStudents.any((s) => s['id'] == student['id']);
    final hasExistingChat = student['hasExistingChat'] as bool;
    final courses = (student['courses'] as List).cast<String>();

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isDark ? AppColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? AppColors.primaryBlue : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: () => _toggleStudentSelection(student),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Selection Checkbox
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryBlue
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryBlue
                        : Colors.grey[400]!,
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
              
              // Student Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            student['name'],
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.lightTextPrimary,
                            ),
                          ),
                        ),
                        if (hasExistingChat)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Existing Chat',
                              style: TextStyle(
                                color: Colors.green[700],
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    
                    const SizedBox(height: 4),
                    
                    Text(
                      student['matric'],
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                    
                    const SizedBox(height: 8),
                    
                    // Course Tags
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: courses.map((course) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            course,
                            style: TextStyle(
                              color: Colors.blue[700],
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(width: 12),
              
              // Action Button
              if (hasExistingChat)
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline),
                  color: AppColors.primaryBlue,
                  onPressed: () {
                    // Open existing chat
                  },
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
    final filteredStudents = _filteredStudents;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text(
          'Add Student Chat',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              border: Border(
                bottom: BorderSide(
                  color: isDark
                      ? Colors.grey[800]!
                      : Colors.grey[200]!,
                ),
              ),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search by name or matric number...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: isDark
                    ? AppColors.darkBackground
                    : Colors.grey[100],
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                            _searchController.clear();
                          });
                        },
                      )
                    : null,
              ),
            ),
          ),
          
          // Selection Info
          if (_selectedStudents.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withOpacity(0.1),
                border: Border(
                  bottom: BorderSide(
                    color: AppColors.primaryBlue.withOpacity(0.3),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _selectedStudents.length.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${_selectedStudents.length} student${_selectedStudents.length > 1 ? 's' : ''} selected',
                      style: TextStyle(
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedStudents.clear();
                      });
                    },
                    child: const Text('Clear'),
                  ),
                ],
              ),
            ),
          
          // Students List
          Expanded(
            child: filteredStudents.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.person_search_outlined,
                          size: 80,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'No Students Found',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Try searching with a different name or matric number',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredStudents.length,
                    itemBuilder: (context, index) {
                      return _buildStudentCard(filteredStudents[index]);
                    },
                  ),
          ),
          
          // Action Buttons
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              border: Border(
                top: BorderSide(
                  color: isDark
                      ? Colors.grey[800]!
                      : Colors.grey[200]!,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _selectedStudents.isNotEmpty
                        ? _startGroupChat
                        : null,
                    icon: const Icon(Icons.group_add),
                    label: const Text('Create Group'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryBlue,
                      side: const BorderSide(color: AppColors.primaryBlue),
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _createChats,
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: Text(
                      _selectedStudents.isEmpty
                          ? 'Add Chat'
                          : 'Add ${_selectedStudents.length} Chat${_selectedStudents.length > 1 ? 's' : ''}',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}