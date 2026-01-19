// // lib/student/screens/messages/course/course_announcements_screen.dart
// import 'package:flutter/material.dart';
// import 'package:catuc/theme/app_colors.dart';
// import 'package:catuc/services/messaging_service.dart';
// import 'package:catuc/student/screens/messages/data/chat_data.dart';

// class CourseAnnouncementsScreen extends StatefulWidget {
//   final Chat courseChat;

//   const CourseAnnouncementsScreen({super.key, required this.courseChat});

//   @override
//   State<CourseAnnouncementsScreen> createState() => _CourseAnnouncementsScreenState();
// }

// class _CourseAnnouncementsScreenState extends State<CourseAnnouncementsScreen> {
//   final MessagingService _messagingService = MessagingService();
//   List<Announcement> _announcements = [];
//   bool _isLoading = true;
//   bool _isTeacher = false;

//   @override
//   void initState() {
//     super.initState();
//     _loadAnnouncements();
//     _checkIfTeacher();
//   }

//   Future<void> _loadAnnouncements() async {
//     try {
//       final announcements = await _messagingService.getCourseAnnouncements(widget.courseChat.id);
      
//       setState(() {
//         _announcements = announcements;
//         _isLoading = false;
//       });
//     } catch (e) {
//       print('❌ Error loading announcements: $e');
//       setState(() => _isLoading = false);
//     }
//   }

//   Future<void> _checkIfTeacher() async {
//     // Check if current user is teacher of this course
//     // You'll need to implement this based on your user role system
//     setState(() {
//       _isTeacher = false; // Implement this check
//     });
//   }

//   void _showCreateAnnouncementDialog() {
//     final titleController = TextEditingController();
//     final contentController = TextEditingController();
//     String selectedType = 'general';

//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Create Announcement'),
//         content: SingleChildScrollView(
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               TextField(
//                 controller: titleController,
//                 decoration: const InputDecoration(
//                   labelText: 'Title',
//                   border: OutlineInputBorder(),
//                 ),
//               ),
//               const SizedBox(height: 16),
//               DropdownButtonFormField<String>(
//                 value: selectedType,
//                 decoration: const InputDecoration(
//                   labelText: 'Type',
//                   border: OutlineInputBorder(),
//                 ),
//                 items: const [
//                   DropdownMenuItem(value: 'general', child: Text('General')),
//                   DropdownMenuItem(value: 'assignment', child: Text('Assignment')),
//                   DropdownMenuItem(value: 'exam', child: Text('Exam')),
//                   DropdownMenuItem(value: 'important', child: Text('Important')),
//                   DropdownMenuItem(value: 'resource', child: Text('Resource')),
//                 ],
//                 onChanged: (value) => selectedType = value!,
//               ),
//               const SizedBox(height: 16),
//               TextField(
//                 controller: contentController,
//                 maxLines: 5,
//                 decoration: const InputDecoration(
//                   labelText: 'Content',
//                   border: OutlineInputBorder(),
//                 ),
//               ),
//             ],
//           ),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text('Cancel'),
//           ),
//           ElevatedButton(
//             onPressed: () async {
//               if (titleController.text.isEmpty || contentController.text.isEmpty) {
//                 return;
//               }

//               final announcement = await _messagingService.createAnnouncement(
//                 courseChatId: widget.courseChat.id,
//                 title: titleController.text,
//                 content: contentController.text,
//                 type: selectedType,
//               );

//               if (announcement != null) {
//                 setState(() {
//                   _announcements.insert(0, announcement);
//                 });
//                 Navigator.pop(context);
//               }
//             },
//             child: const Text('Create'),
//           ),
//         ],
//       ),
//     );
//   }

//   Color _getAnnouncementColor(String type) {
//     switch (type) {
//       case 'important':
//         return Colors.red;
//       case 'exam':
//         return Colors.orange;
//       case 'assignment':
//         return Colors.blue;
//       case 'resource':
//         return Colors.green;
//       default:
//         return Colors.grey;
//     }
//   }

//   IconData _getAnnouncementIcon(String type) {
//     switch (type) {
//       case 'important':
//         return Icons.error_outline;
//       case 'exam':
//         return Icons.assignment;
//       case 'assignment':
//         return Icons.assignment_turned_in;
//       case 'resource':
//         return Icons.attach_file;
//       default:
//         return Icons.announcement;
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;

//     return Scaffold(
//       backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
//       appBar: AppBar(
//         title: Text('${widget.courseChat.name} Announcements'),
//         actions: [
//           if (_isTeacher)
//             IconButton(
//               icon: const Icon(Icons.add),
//               onPressed: _showCreateAnnouncementDialog,
//               tooltip: 'Create Announcement',
//             ),
//           IconButton(
//             icon: const Icon(Icons.refresh),
//             onPressed: _loadAnnouncements,
//             tooltip: 'Refresh',
//           ),
//         ],
//       ),
//       body: _isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : _announcements.isEmpty
//               ? Center(
//                   child: Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Icon(
//                         Icons.announcement,
//                         size: 64,
//                         color: isDark ? Colors.grey[600] : Colors.grey[400],
//                       ),
//                       const SizedBox(height: 16),
//                       Text(
//                         'No announcements yet',
//                         style: TextStyle(
//                           fontSize: 18,
//                           color: isDark ? Colors.white : Colors.black,
//                         ),
//                       ),
//                       if (_isTeacher)
//                         Padding(
//                           padding: const EdgeInsets.only(top: 16),
//                           child: ElevatedButton(
//                             onPressed: _showCreateAnnouncementDialog,
//                             child: const Text('Create First Announcement'),
//                           ),
//                         ),
//                     ],
//                   ),
//                 )
//               : ListView.builder(
//                   padding: const EdgeInsets.all(16),
//                   itemCount: _announcements.length,
//                   itemBuilder: (context, index) {
//                     final announcement = _announcements[index];
//                     final color = _getAnnouncementColor(announcement.type);
                    
//                     return Card(
//                       elevation: announcement.isPinned ? 4 : 2,
//                       color: isDark ? Colors.grey[900] : Colors.white,
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(12),
//                         side: BorderSide(
//                           color: announcement.isImportant ? Colors.red : Colors.transparent,
//                           width: announcement.isImportant ? 2 : 0,
//                         ),
//                       ),
//                       child: Padding(
//                         padding: const EdgeInsets.all(16),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Row(
//                               children: [
//                                 Icon(
//                                   _getAnnouncementIcon(announcement.type),
//                                   color: color,
//                                 ),
//                                 const SizedBox(width: 12),
//                                 Expanded(
//                                   child: Text(
//                                     announcement.title,
//                                     style: TextStyle(
//                                       fontSize: 18,
//                                       fontWeight: FontWeight.bold,
//                                       color: isDark ? Colors.white : Colors.black,
//                                     ),
//                                   ),
//                                 ),
//                                 if (announcement.isPinned)
//                                   const Icon(Icons.push_pin, size: 16, color: Colors.amber),
//                               ],
//                             ),
//                             const SizedBox(height: 8),
//                             Text(
//                               announcement.content,
//                               style: TextStyle(
//                                 color: isDark ? Colors.grey[300] : Colors.grey[700],
//                               ),
//                             ),
//                             const SizedBox(height: 12),
//                             Divider(color: isDark ? Colors.grey[700] : Colors.grey[300]),
//                             Row(
//                               children: [
//                                 CircleAvatar(
//                                   radius: 12,
//                                   backgroundColor: color.withOpacity(0.2),
//                                   child: Text(
//                                     announcement.createdByName[0].toUpperCase(),
//                                     style: TextStyle(
//                                       fontSize: 10,
//                                       color: color,
//                                       fontWeight: FontWeight.bold,
//                                     ),
//                                   ),
//                                 ),
//                                 const SizedBox(width: 8),
//                                 Text(
//                                   announcement.createdByName,
//                                   style: TextStyle(
//                                     fontSize: 12,
//                                     color: isDark ? Colors.grey[400] : Colors.grey[600],
//                                   ),
//                                 ),
//                                 const Spacer(),
//                                 Text(
//                                   announcement.formattedDate,
//                                   style: TextStyle(
//                                     fontSize: 12,
//                                     color: isDark ? Colors.grey[500] : Colors.grey[600],
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ],
//                         ),
//                       ),
//                     );
//                   },
//                 ),
//     );
//   }
// }