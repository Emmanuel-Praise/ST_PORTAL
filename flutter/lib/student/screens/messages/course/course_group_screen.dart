// // lib/student/screens/messages/course/course_groups_screen.dart

// import 'package:flutter/material.dart';
// import 'package:catuc/theme/app_colors.dart';
// import 'package:catuc/student/screens/messages/data/chat_data.dart';
// import 'package:catuc/services/messaging_service.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:catuc/student/screens/messages/course/course_chat_screen.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';

// class CourseGroupsScreen extends StatefulWidget {
//   const CourseGroupsScreen({super.key});

//   @override
//   State<CourseGroupsScreen> createState() => _CourseGroupsScreenState();
// }

// class _CourseGroupsScreenState extends State<CourseGroupsScreen> {
//   final MessagingService _messagingService = MessagingService();
//   bool _isLoading = true;
//   List<dynamic> _courseGroups = [];
//   String? _currentUserId;
  
//   final String _baseUrl = 'http://192.168.1.196:8080/api/messaging';

//   @override
//   void initState() {
//     super.initState();
//     _initialize();
//   }

//   Future<void> _initialize() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       _currentUserId = prefs.getString('user_id');
      
//       await _messagingService.initialize();
//       await _loadCourseGroups();
//     } catch (e) {
//       print('Error initializing course groups: $e');
//       setState(() => _isLoading = false);
//     }
//   }

//   Future<void> _loadCourseGroups() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final token = prefs.getString('auth_token');

//       if (token == null) {
//         print('No auth token found');
//         setState(() => _isLoading = false);
//         return;
//       }

//       final response = await http.get(
//         Uri.parse('$_baseUrl/course-groups/'),
//         headers: {
//           'Content-Type': 'application/json',
//           'Authorization': 'Token $token',
//         },
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         setState(() {
//           _courseGroups = data['results'] ?? data;
//           _isLoading = false;
//         });
//       } else {
//         print('Failed to load course groups: ${response.statusCode}');
//         setState(() => _isLoading = false);
//       }
//     } catch (e) {
//       print('Error loading course groups: $e');
//       setState(() => _isLoading = false);
//     }
//   }

//   Color _getCourseColor(String courseCode) {
//     // Different colors for different course codes
//     final hash = courseCode.hashCode;
//     final colors = [
//       AppColors.primaryBlue,
//       Colors.green,
//       Colors.orange,
//       Colors.purple,
//       Colors.teal,
//       Colors.indigo,
//     ];
//     return colors[hash.abs() % colors.length];
//   }

//   Widget _buildCourseGroupCard(dynamic courseGroup, BuildContext context, bool isDark) {
//     final group = courseGroup['group'];
//     final course = courseGroup['course'];
//     final teacher = courseGroup['teacher'];
    
//     final courseCode = course['code'] ?? 'N/A';
//     final courseName = course['name'] ?? 'Course';
//     final teacherName = teacher != null 
//         ? '${teacher['first_name']} ${teacher['last_name']}' 
//         : 'Teacher';
    
//     return Card(
//       margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//       elevation: 2,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: InkWell(
//         borderRadius: BorderRadius.circular(12),
//         onTap: () {
//           // Create chat object from course group
//           final chat = Chat(
//             id: group['conversation_id']?.toString() ?? '',
//             name: group['name'] ?? courseName,
//             subtitle: courseCode,
//             participants: group['participants']?.cast<String>() ?? [],
//             lastMessage: null,
//             lastActive: DateTime.now(),
//             type: ChatType.course,
//             isPinned: false,
//             unreadCount: 0,
//             isGroup: true,
//             groupCode: group['code'],
//             description: group['description'],
//             avatarColor: _getCourseColor(courseCode),
//             avatarUrl: group['avatar'],
//             courseData: course,
//           );
          
//           Navigator.push(
//             context,
//             MaterialPageRoute(
//               builder: (context) => CourseChatScreen(
//                 chat: chat,
//                 courseGroup: courseGroup,
//               ),
//             ),
//           );
//         },
//         child: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Row(
//             children: [
//               // Course avatar
//               Container(
//                 width: 60,
//                 height: 60,
//                 decoration: BoxDecoration(
//                   color: _getCourseColor(courseCode),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: Center(
//                   child: Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Text(
//                         courseCode.split(' ').first,
//                         style: const TextStyle(
//                           fontSize: 14,
//                           fontWeight: FontWeight.bold,
//                           color: Colors.white,
//                         ),
//                       ),
//                       const SizedBox(height: 2),
//                       const Icon(
//                         Icons.school,
//                         size: 20,
//                         color: Colors.white,
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
              
//               const SizedBox(width: 16),
              
//               // Course info
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       courseName,
//                       style: TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.w600,
//                         color: isDark ? Colors.white : Colors.black,
//                       ),
//                       maxLines: 2,
//                       overflow: TextOverflow.ellipsis,
//                     ),
                    
//                     const SizedBox(height: 4),
                    
//                     Text(
//                       courseCode,
//                       style: TextStyle(
//                         fontSize: 14,
//                         color: isDark ? Colors.grey[400] : Colors.grey[600],
//                       ),
//                     ),
                    
//                     const SizedBox(height: 4),
                    
//                     Row(
//                       children: [
//                         Icon(
//                           Icons.person,
//                           size: 14,
//                           color: isDark ? Colors.grey[500] : Colors.grey[600],
//                         ),
//                         const SizedBox(width: 4),
//                         Text(
//                           teacherName,
//                           style: TextStyle(
//                             fontSize: 12,
//                             color: isDark ? Colors.grey[400] : Colors.grey[600],
//                           ),
//                         ),
//                       ],
//                     ),
                    
//                     const SizedBox(height: 4),
                    
//                     Row(
//                       children: [
//                         Icon(
//                           Icons.group,
//                           size: 14,
//                           color: isDark ? Colors.grey[500] : Colors.grey[600],
//                         ),
//                         const SizedBox(width: 4),
//                         Text(
//                           '${group['members_count'] ?? 0} members',
//                           style: TextStyle(
//                             fontSize: 12,
//                             color: isDark ? Colors.grey[400] : Colors.grey[600],
//                           ),
//                         ),
//                       ],
//                     ),
//                   ],
//                 ),
//               ),
              
//               // Course badge
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: AppColors.primaryBlue.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(6),
//                   border: Border.all(
//                     color: AppColors.primaryBlue.withOpacity(0.3),
//                   ),
//                 ),
//                 child: const Text(
//                   'COURSE',
//                   style: TextStyle(
//                     fontSize: 10,
//                     fontWeight: FontWeight.bold,
//                     color: AppColors.primaryBlue,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildEmptyState(bool isDark) {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(
//             Icons.school_outlined,
//             size: 80,
//             color: isDark ? Colors.grey[600] : Colors.grey[400],
//           ),
//           const SizedBox(height: 20),
//           Text(
//             'No Course Groups',
//             style: TextStyle(
//               fontSize: 18,
//               fontWeight: FontWeight.w600,
//               color: isDark ? Colors.white : Colors.black,
//             ),
//           ),
//           const SizedBox(height: 10),
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 40),
//             child: Text(
//               'You will see course groups here when you are enrolled in courses',
//               style: TextStyle(
//                 color: isDark ? Colors.grey[400] : Colors.grey[600],
//               ),
//               textAlign: TextAlign.center,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;

//     return Scaffold(
//       backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
//       appBar: AppBar(
//         backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
//         elevation: 0,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: const Text('Course Groups'),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.refresh),
//             onPressed: _loadCourseGroups,
//           ),
//         ],
//       ),
//       body: _isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : _courseGroups.isEmpty
//               ? _buildEmptyState(isDark)
//               : RefreshIndicator(
//                   onRefresh: _loadCourseGroups,
//                   child: ListView.separated(
//                     padding: const EdgeInsets.symmetric(vertical: 16),
//                     itemCount: _courseGroups.length,
//                     separatorBuilder: (context, index) => const SizedBox(height: 8),
//                     itemBuilder: (context, index) {
//                       return _buildCourseGroupCard(
//                         _courseGroups[index],
//                         context,
//                         isDark,
//                       );
//                     },
//                   ),
//                 ),
//     );
//   }
// }