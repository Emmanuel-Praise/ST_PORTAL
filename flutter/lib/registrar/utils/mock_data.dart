// // lib/registrar/utils/mock_data.dart - CORRECTED VERSION
// import 'dart:math';
// import '../models/student.dart';
// import '../models/teacher.dart';
// import '../models/dean.dart';
// import '../models/registration_request.dart';

// class MockData {
//   static final Random _random = Random();

//   // Faculties and departments
//   static final List<String> faculties = [
//     'Faculty of Engineering',
//     'Faculty of Science',
//     'Faculty of Arts',
//     'Faculty of Social Sciences',
//     'Faculty of Medicine',
//     'Faculty of Law',
//     'Faculty of Business',
//   ];

//   static final Map<String, List<String>> departments = {
//     'Faculty of Engineering': [
//       'Computer Engineering',
//       'Electrical Engineering',
//       'Mechanical Engineering',
//       'Civil Engineering',
//     ],
//     'Faculty of Science': [
//       'Computer Science',
//       'Mathematics',
//       'Physics',
//       'Chemistry',
//       'Biology',
//     ],
//     'Faculty of Arts': [
//       'English Literature',
//       'History',
//       'Philosophy',
//       'Linguistics',
//     ],
//     'Faculty of Social Sciences': [
//       'Sociology',
//       'Psychology',
//       'Economics',
//       'Political Science',
//     ],
//     'Faculty of Medicine': [
//       'Medicine',
//       'Nursing',
//       'Pharmacy',
//       'Dentistry',
//     ],
//     'Faculty of Law': [
//       'Civil Law',
//       'Criminal Law',
//       'International Law',
//       'Business Law',
//     ],
//     'Faculty of Business': [
//       'Accounting',
//       'Finance',
//       'Marketing',
//       'Management',
//     ],
//   };

//   static final List<String> levels = ['100', '200', '300', '400', '500'];
//   static final List<String> courses = [
//     'Introduction to Programming',
//     'Calculus I',
//     'Physics 101',
//     'English Composition',
//     'Data Structures',
//     'Algorithms',
//     'Database Systems',
//     'Software Engineering',
//     'Computer Networks',
//     'Artificial Intelligence',
//   ];

//   // Sample names for mock data
//   static final List<String> firstNames = [
//     'John', 'Mary', 'David', 'Sarah', 'Michael', 'Jennifer', 'James', 'Lisa',
//     'Robert', 'Susan', 'William', 'Karen', 'Joseph', 'Nancy', 'Thomas', 'Betty'
//   ];

//   static final List<String> lastNames = [
//     'Smith', 'Johnson', 'Williams', 'Brown', 'Jones', 'Garcia', 'Miller',
//     'Davis', 'Rodriguez', 'Martinez', 'Hernandez', 'Lopez', 'Gonzalez',
//   ];

//   // Generate mock students
//   static List<Student> getStudents({int count = 20}) {
//     return List.generate(count, (index) {
//       final faculty = faculties[_random.nextInt(faculties.length)];
//       final deptList = departments[faculty] ?? ['General Studies'];
//       final department = deptList[_random.nextInt(deptList.length)];
      
//       return Student(
//         id: index + 1, // Changed from string to int to match your model
//         matricule: '${DateTime.now().year}${_random.nextInt(9000) + 1000}',
//         fullName: '${firstNames[_random.nextInt(firstNames.length)]} '
//                   '${lastNames[_random.nextInt(lastNames.length)]}',
//         email: 'student${index + 1}@university.edu',
//         phone: '+237 6${_random.nextInt(90000000) + 10000000}',
//         faculty: faculty,
//         department: department,
//         level: levels[_random.nextInt(levels.length)],
//       );
//     });
//   }

//   // Generate mock teachers - FIXED
//   static List<Teacher> getTeachers({int count = 8}) {
//     return List.generate(count, (index) {
//       final faculty = faculties[_random.nextInt(faculties.length)];
//       final deptList = departments[faculty] ?? ['General Studies'];
//       final department = deptList[_random.nextInt(deptList.length)];
      
//       // Generate random courses (2-4 courses per teacher)
//       final courseCount = _random.nextInt(3) + 2;
//       final teacherCourses = List.generate(courseCount, 
//         (i) => courses[_random.nextInt(courses.length)]
//       ).toSet().toList(); // Remove duplicates

//       return Teacher(
//         id: index + 1, // Changed from string to int
//         teacherId: 'TE-${_random.nextInt(9000) + 1000}',
//         fullName: 'Prof. ${firstNames[_random.nextInt(firstNames.length)]} '
//                   '${lastNames[_random.nextInt(lastNames.length)]}',
//         email: 'teacher${index + 1}@university.edu',
//         phone: '+237 6${_random.nextInt(90000000) + 10000000}',
//         faculty: faculty,
//         department: department,
//         courses: teacherCourses,
//       );
//     });
//   }

//   // Generate mock deans - FIXED
//   static List<Dean> getDeans({int count = 5}) {
//     return List.generate(count, (index) {
//       final faculty = faculties[_random.nextInt(faculties.length)];
      
//       return Dean(
//         id: index + 1, // Changed from string to int
//         deanId: 'DE-${_random.nextInt(9000) + 1000}',
//         fullName: 'Dean ${firstNames[_random.nextInt(firstNames.length)]} '
//                   '${lastNames[_random.nextInt(lastNames.length)]}',
//         email: 'dean${index + 1}@university.edu',
//         phone: '+237 6${_random.nextInt(90000000) + 10000000}',
//         faculty: faculty,
//       );
//     });
//   }

//   // Generate mock registration requests - FIXED
//   static List<RegistrationRequest> getPendingRequests({int count = 7}) {
//     return List.generate(count, (index) {
//       final faculty = faculties[_random.nextInt(faculties.length)];
//       final deptList = departments[faculty] ?? ['General Studies'];
//       final department = deptList[_random.nextInt(deptList.length)];
      
//       // Generate request date within last 30 days
//       final requestDate = DateTime.now().subtract(Duration(days: _random.nextInt(30)));
      
//       return RegistrationRequest(
//         id: 'req_${_random.nextInt(10000)}',
//         fullName: '${firstNames[_random.nextInt(firstNames.length)]} '
//                   '${lastNames[_random.nextInt(lastNames.length)]}',
//         email: 'applicant${index + 1}@gmail.com',
//         phone: '+237 6${_random.nextInt(90000000) + 10000000}',
//         faculty: faculty,
//         department: department,
//         level: levels[_random.nextInt(levels.length)],
//         matriculeProposed: '${DateTime.now().year}${_random.nextInt(9000) + 1000}',
//         requestDate: requestDate,
//         status: 'pending',
//       );
//     });
//   }

//   // ID generators for new entries
//   static String generateTeacherId() {
//     return 'TE-${_random.nextInt(9000) + 1000}';
//   }

//   static String generateDeanId() {
//     return 'DE-${_random.nextInt(9000) + 1000}';
//   }

//   static String generateMatricule() {
//     return '${DateTime.now().year}${_random.nextInt(9000) + 1000}';
//   }

//   static String generateId() {
//     return 'id_${DateTime.now().millisecondsSinceEpoch}_${_random.nextInt(1000)}';
//   }
// }