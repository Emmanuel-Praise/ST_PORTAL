import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';

class TeacherRoomManagement extends StatefulWidget {
  const TeacherRoomManagement({super.key});

  @override
  State<TeacherRoomManagement> createState() => _TeacherRoomManagementState();
}

class _TeacherRoomManagementState extends State<TeacherRoomManagement> {
  // Dummy room data
  final List<Map<String, dynamic>> _rooms = [
    {
      'id': '1',
      'name': 'Monday Office Hours',
      'code': 'ROOM-8921',
      'type': 'Office Hours',
      'memberCount': 12,
      'createdAt': DateTime.now().subtract(const Duration(days: 2)),
      'expiryDate': DateTime.now().add(const Duration(days: 5)),
      'isActive': true,
      'requiresApproval': true,
      'pendingRequests': 3,
    },
    {
      'id': '2',
      'name': 'CS101 Exam Review',
      'code': 'ROOM-6154',
      'type': 'Exam Review',
      'memberCount': 45,
      'createdAt': DateTime.now().subtract(const Duration(days: 7)),
      'expiryDate': DateTime.now().add(const Duration(days: 1)),
      'isActive': true,
      'requiresApproval': false,
      'pendingRequests': 0,
    },
    {
      'id': '3',
      'name': 'Data Structures Q&A',
      'code': 'ROOM-3278',
      'type': 'Q&A Session',
      'memberCount': 25,
      'createdAt': DateTime.now().subtract(const Duration(days: 14)),
      'expiryDate': DateTime.now().subtract(const Duration(days: 1)),
      'isActive': false,
      'requiresApproval': true,
      'pendingRequests': 0,
    },
    {
      'id': '4',
      'name': 'Project Discussion',
      'code': 'ROOM-1492',
      'type': 'Project Discussion',
      'memberCount': 8,
      'createdAt': DateTime.now().subtract(const Duration(days: 3)),
      'expiryDate': DateTime.now().add(const Duration(days: 30)),
      'isActive': true,
      'requiresApproval': true,
      'pendingRequests': 2,
    },
  ];

  void _showRoomDetails(Map<String, dynamic> room) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Room Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.purple.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.meeting_room,
                          color: Colors.purple,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              room['name'],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              room['type'],
                              style: TextStyle(
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: room['isActive']
                              ? Colors.green.withOpacity(0.1)
                              : Colors.grey.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          room['isActive'] ? 'ACTIVE' : 'EXPIRED',
                          style: TextStyle(
                            color: room['isActive']
                                ? Colors.green[700]
                                : Colors.grey[700],
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Room Code
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.purple.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.purple.withOpacity(0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.grey[300]!),
                                ),
                                child: Text(
                                  room['code'],
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            IconButton(
                              icon: const Icon(Icons.content_copy),
                              onPressed: () {
                                // Copy to clipboard
                              },
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.purple.withOpacity(0.1),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Stats
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildRoomStat(
                        icon: Icons.people,
                        value: room['memberCount'].toString(),
                        label: 'Members',
                        color: Colors.blue,
                      ),
                      _buildRoomStat(
                        icon: Icons.pending_actions,
                        value: room['pendingRequests'].toString(),
                        label: 'Pending',
                        color: Colors.orange,
                      ),
                      _buildRoomStat(
                        icon: Icons.calendar_today,
                        value: '${_daysUntil(room['expiryDate'])}d',
                        label: 'Expires',
                        color: _daysUntil(room['expiryDate']) <= 1
                            ? Colors.red
                            : Colors.green,
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 20),
                  
                  // Settings
                  SwitchListTile(
                    title: const Text('Room Active'),
                    subtitle: const Text('Enable/disable room access'),
                    value: room['isActive'],
                    onChanged: (value) {
                      setState(() {
                        room['isActive'] = value;
                        // Update in main list
                        final index = _rooms.indexWhere((r) => r['id'] == room['id']);
                        if (index != -1) {
                          _rooms[index]['isActive'] = value;
                        }
                      });
                    },
                    activeThumbColor: Colors.green,
                  ),
                  
                  SwitchListTile(
                    title: const Text('Require Approval'),
                    subtitle: const Text('Approve each join request'),
                    value: room['requiresApproval'],
                    onChanged: (value) {
                      setState(() {
                        room['requiresApproval'] = value;
                      });
                    },
                    activeThumbColor: AppColors.primaryBlue,
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Actions
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            // View members
                          },
                          icon: const Icon(Icons.people),
                          label: const Text('View Members'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: room['pendingRequests'] > 0
                              ? () {
                                  // View requests
                                }
                              : null,
                          icon: const Icon(Icons.person_add),
                          label: const Text('Requests'),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 12),
                  
                  ElevatedButton.icon(
                    onPressed: () {
                      // Enter room
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Enter Room'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                  
                  const SizedBox(height: 30),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showCreateRoomDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create New Room'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Would you like to create a new join-by-code room?'),
            SizedBox(height: 16),
            Text(
              'Rooms are perfect for temporary discussions like office hours, study sessions, or exam reviews.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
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
              // Navigate to create room screen
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple,
              foregroundColor: Colors.white,
            ),
            child: const Text('Create Room'),
          ),
        ],
      ),
    );
  }

  void _deleteRoom(Map<String, dynamic> room) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Room?'),
        content: Text('Are you sure you want to delete "${room['name']}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _rooms.removeWhere((r) => r['id'] == room['id']);
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _buildRoomStat({required IconData icon, required String value, required String label, required Color color}) {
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
            fontSize: 16,
            fontWeight: FontWeight.w700,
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

  Widget _buildRoomCard(Map<String, dynamic> room) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isActive = room['isActive'];
    final bool hasPending = room['pendingRequests'] > 0;
    final daysUntilExpiry = _daysUntil(room['expiryDate']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.2)
                : Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showRoomDetails(room),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        room['name'],
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isActive
                            ? Colors.green.withOpacity(0.1)
                            : Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isActive ? 'Active' : 'Expired',
                        style: TextStyle(
                          color: isActive
                              ? Colors.green[700]
                              : Colors.grey[700],
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 8),
                
                // Room Type & Code
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.purple.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        room['type'],
                        style: TextStyle(
                          color: Colors.purple[700],
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        room['code'],
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Stats Row
                Row(
                  children: [
                    _buildRoomMiniStat(
                      icon: Icons.people_outline,
                      value: room['memberCount'].toString(),
                    ),
                    const SizedBox(width: 16),
                    if (hasPending)
                      _buildRoomMiniStat(
                        icon: Icons.pending_actions,
                        value: '${room['pendingRequests']} pending',
                        color: Colors.orange,
                      ),
                    const Spacer(),
                    
                    // Expiry Indicator
                    if (isActive)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: daysUntilExpiry <= 1
                              ? Colors.red.withOpacity(0.1)
                              : daysUntilExpiry <= 3
                                  ? Colors.orange.withOpacity(0.1)
                                  : Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.timer,
                              size: 12,
                              color: daysUntilExpiry <= 1
                                  ? Colors.red
                                  : daysUntilExpiry <= 3
                                      ? Colors.orange
                                      : Colors.green,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              daysUntilExpiry == 0
                                  ? 'Expires today'
                                  : daysUntilExpiry == 1
                                      ? '1 day left'
                                      : '$daysUntilExpiry days left',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: daysUntilExpiry <= 1
                                    ? Colors.red
                                    : daysUntilExpiry <= 3
                                        ? Colors.orange
                                        : Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          // Enter room
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.purple,
                          side: const BorderSide(color: Colors.purple),
                        ),
                        child: const Text('Enter'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      color: Colors.red,
                      onPressed: () => _deleteRoom(room),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoomMiniStat({required IconData icon, required String value, Color? color}) {
    return Row(
      children: [
        Icon(
          icon,
          size: 14,
          color: color ?? Colors.grey[600],
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            color: color ?? Colors.grey[600],
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  int _daysUntil(DateTime date) {
    final now = DateTime.now();
    final difference = date.difference(now);
    return difference.inDays;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeRooms = _rooms.where((room) => room['isActive']).toList();
    final expiredRooms = _rooms.where((room) => !room['isActive']).toList();

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text(
          'Room Management',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreateRoomDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stats Summary
            Card(
              color: Colors.purple.withOpacity(0.05),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.purple.withOpacity(0.1)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSummaryStat(
                          value: _rooms.length.toString(),
                          label: 'Total Rooms',
                          color: Colors.purple,
                        ),
                        _buildSummaryStat(
                          value: activeRooms.length.toString(),
                          label: 'Active',
                          color: Colors.green,
                        ),
                        _buildSummaryStat(
                          value: expiredRooms.length.toString(),
                          label: 'Expired',
                          color: Colors.grey,
                        ),
                        _buildSummaryStat(
                          value: _rooms
                              .where((room) => room['pendingRequests'] > 0)
                              .length
                              .toString(),
                          label: 'Pending',
                          color: Colors.orange,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _showCreateRoomDialog,
                      icon: const Icon(Icons.add),
                      label: const Text('Create New Room'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 48),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Active Rooms
            if (activeRooms.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Active Rooms',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${activeRooms.length} rooms',
                      style: TextStyle(
                        color: Colors.green[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...activeRooms.map(_buildRoomCard),
              const SizedBox(height: 24),
            ],
            
            // Expired Rooms
            if (expiredRooms.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Expired Rooms',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${expiredRooms.length} rooms',
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...expiredRooms.map(_buildRoomCard),
            ],
            
            if (_rooms.isEmpty) ...[
              const SizedBox(height: 60),
              Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.meeting_room_outlined,
                      size: 80,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'No Rooms Yet',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Create your first room for office hours, study sessions, or exam reviews.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _showCreateRoomDialog,
                      icon: const Icon(Icons.add),
                      label: const Text('Create First Room'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryStat({required String value, required String label, required Color color}) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.circle,
            size: 12,
            color: color,
          ),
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
}