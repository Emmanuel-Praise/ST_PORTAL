// // lib/student/screens/messages/course/course_info_screen.dart
// import 'package:flutter/material.dart';
// import 'package:catuc/theme/app_colors.dart';
// import 'package:catuc/student/screens/messages/data/chat_data.dart';
// import 'package:catuc/student/screens/messages/data/user_data.dart';
// import 'package:catuc/services/messaging_service.dart';

// class CourseInfoScreen extends StatefulWidget {
//   final Chat courseChat;

//   const CourseInfoScreen({super.key, required this.courseChat});

//   @override
//   State<CourseInfoScreen> createState() => _CourseInfoScreenState();
// }

// class _CourseInfoScreenState extends State<CourseInfoScreen> {
//   final MessagingService _messagingService = MessagingService();
//   List<User> _members = [];
//   bool _isLoading = true;

//   @override
//   void initState() {
//     super.initState();
//     _loadCourseMembers();
//   }

//   Future<void> _loadCourseMembers() async {
//     try {
//       final members =
//           await _messagingService.getCourseMembers(widget.courseChat.id);

//       setState(() {
//         _members = members;
//         _isLoading = false;
//       });
//     } catch (e) {
//       print('❌ Error loading course members: $e');
//       setState(() => _isLoading = false);
//     }
//   }

//   Color _getUserTypeColor(String userType) {
//     switch (userType.toLowerCase()) {
//       case 'teacher':
//         return Colors.orange;
//       case 'dean':
//         return Colors.purple;
//       case 'staff':
//         return Colors.blueAccent;
//       case 'student':
//       default:
//         return AppColors.primaryBlue;
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     final courseInfo = widget.courseChat.courseInfo;

//     return Scaffold(
//       backgroundColor:
//           isDark ? AppColors.darkBackground : AppColors.lightBackground,
//       appBar: AppBar(
//         title: const Text('Course Info'),
//       ),
//       body: _isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : SingleChildScrollView(
//               child: Column(
//                 children: [
//                   // Course Header
//                   Container(
//                     padding: const EdgeInsets.all(20),
//                     color:
//                         isDark ? AppColors.darkSurface : AppColors.lightSurface,
//                     child: Column(
//                       children: [
//                         Container(
//                           width: 100,
//                           height: 100,
//                           decoration: BoxDecoration(
//                             borderRadius: BorderRadius.circular(20),
//                             color: widget.courseChat.avatarColor,
//                           ),
//                           child: Center(
//                             child: Icon(
//                               Icons.school,
//                               size: 48,
//                               color: Colors.white,
//                             ),
//                           ),
//                         ),
//                         const SizedBox(height: 16),
//                         Text(
//                           courseInfo?.code ?? widget.courseChat.name,
//                           style: TextStyle(
//                             fontSize: 24,
//                             fontWeight: FontWeight.bold,
//                             color: isDark ? Colors.white : Colors.black,
//                           ),
//                         ),
//                         Text(
//                           widget.courseChat.courseName ??
//                               widget.courseChat.subtitle ??
//                               'Course Chat',
//                           textAlign: TextAlign.center,
//                           style: TextStyle(
//                             fontSize: 16,
//                             color: isDark ? Colors.grey[400] : Colors.grey[600],
//                           ),
//                         ),
//                         const SizedBox(height: 16),
//                         Wrap(
//                           spacing: 8,
//                           runSpacing: 8,
//                           children: [
//                             _buildInfoChip(
//                               Icons.person,
//                               'Teacher: ${courseInfo?.teacherName ?? 'Unknown'}',
//                               isDark,
//                             ),
//                             _buildInfoChip(
//                               Icons.school,
//                               'Level ${courseInfo?.level ?? ''}',
//                               isDark,
//                             ),
//                             _buildInfoChip(
//                               Icons.credit_score,
//                               '${courseInfo?.credits ?? '0'} Credits',
//                               isDark,
//                             ),
//                             _buildInfoChip(
//                               Icons.schedule,
//                               'Semester ${courseInfo?.semester ?? '1'}',
//                               isDark,
//                             ),
//                             if (courseInfo?.faculty.isNotEmpty == true)
//                               _buildInfoChip(
//                                 Icons.apartment,
//                                 courseInfo!.faculty,
//                                 isDark,
//                               ),
//                             if (courseInfo?.department.isNotEmpty == true)
//                               _buildInfoChip(
//                                 Icons.work,
//                                 courseInfo!.department,
//                                 isDark,
//                               ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),

//                   // Members Section
//                   Container(
//                     margin: const EdgeInsets.only(top: 20),
//                     padding: const EdgeInsets.symmetric(horizontal: 16),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           'Members (${_members.length})',
//                           style: TextStyle(
//                             fontSize: 18,
//                             fontWeight: FontWeight.w600,
//                             color: isDark ? Colors.white : Colors.black,
//                           ),
//                         ),
//                         const SizedBox(height: 16),

//                         // Members List
//                         ListView.builder(
//                           shrinkWrap: true,
//                           physics: const NeverScrollableScrollPhysics(),
//                           itemCount: _members.length,
//                           itemBuilder: (context, index) {
//                             final member = _members[index];
//                             return ListTile(
//                               leading: CircleAvatar(
//                                 backgroundColor:
//                                     _getUserTypeColor(member.userType),
//                                 child: Text(
//                                   member.name.substring(0, 1).toUpperCase(),
//                                   style: const TextStyle(
//                                     color: Colors.white,
//                                     fontWeight: FontWeight.bold,
//                                   ),
//                                 ),
//                               ),
//                               title: Row(
//                                 children: [
//                                   Text(
//                                     member.name,
//                                     style: TextStyle(
//                                       fontWeight: member.userType == 'teacher'
//                                           ? FontWeight.bold
//                                           : FontWeight.normal,
//                                       color:
//                                           isDark ? Colors.white : Colors.black,
//                                     ),
//                                   ),
//                                   if (member.userType == 'teacher') ...[
//                                     const SizedBox(width: 8),
//                                     Container(
//                                       padding: const EdgeInsets.symmetric(
//                                         horizontal: 6,
//                                         vertical: 2,
//                                       ),
//                                       decoration: BoxDecoration(
//                                         color: Colors.amber.withOpacity(0.2),
//                                         borderRadius: BorderRadius.circular(4),
//                                         border: Border.all(color: Colors.amber),
//                                       ),
//                                       child: Text(
//                                         'Teacher',
//                                         style: TextStyle(
//                                           fontSize: 10,
//                                           fontWeight: FontWeight.bold,
//                                           color: Colors.amber[800],
//                                         ),
//                                       ),
//                                     ),
//                                   ],
//                                 ],
//                               ),
//                               subtitle: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     member.userType.toUpperCase(),
//                                     style: TextStyle(
//                                       fontSize: 12,
//                                       color: isDark
//                                           ? Colors.grey[400]
//                                           : Colors.grey[600],
//                                     ),
//                                   ),
//                                   if (member.identifier.isNotEmpty)
//                                     Text(
//                                       member.identifier,
//                                       style: TextStyle(
//                                         fontSize: 11,
//                                         color: isDark
//                                             ? Colors.grey[500]
//                                             : Colors.grey[700],
//                                       ),
//                                     ),
//                                 ],
//                               ),
//                             );
//                           },
//                         ),
//                       ],
//                     ),
//                   ),

//                   // Info Notice
//                   Container(
//                     margin: const EdgeInsets.all(16),
//                     padding: const EdgeInsets.all(16),
//                     decoration: BoxDecoration(
//                       color: isDark ? Colors.grey[900] : Colors.grey[100],
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Row(
//                           children: [
//                             Icon(
//                               Icons.info,
//                               color: Colors.blue,
//                               size: 20,
//                             ),
//                             const SizedBox(width: 8),
//                             Text(
//                               'Course Chat Information',
//                               style: TextStyle(
//                                 fontWeight: FontWeight.w600,
//                                 color: Colors.blue,
//                               ),
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 12),
//                         Text(
//                           '• This is an official course communication channel\n'
//                           '• Students cannot leave the course chat\n'
//                           '• Only the course teacher can manage announcements\n'
//                           '• All course participants are automatically added\n'
//                           '• Use this chat for course-related discussions',
//                           style: TextStyle(
//                             color: isDark ? Colors.grey[300] : Colors.grey[700],
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//     );
//   }

//   Widget _buildInfoChip(IconData icon, String text, bool isDark) {
//     return Chip(
//       avatar: Icon(icon, size: 16),
//       label: Text(
//         text,
//         style: TextStyle(
//           fontSize: 12,
//           color: isDark ? Colors.white : Colors.black,
//         ),
//       ),
//       backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
//     );
//   }
// }
