// // lib/providers/profile_provider.dart
// import 'package:catuc/student/models/student_profile.dart';
// import 'package:catuc/student/services/profile_service.dart';
// import 'package:flutter/foundation.dart';


// class ProfileProvider with ChangeNotifier {
//   StudentProfile? _profile;
//   bool _isLoading = false;
//   String _errorMessage = '';

//   StudentProfile? get profile => _profile;
//   bool get isLoading => _isLoading;
//   String get errorMessage => _errorMessage;

//   Future<void> loadProfile(String matricule) async {
//     _isLoading = true;
//     _errorMessage = '';
//     notifyListeners();

//     try {
//       final data = await ProfileService.getStudentProfile(matricule);
//       _profile = StudentProfile.fromJson(data);
//     } catch (e) {
//       _errorMessage = 'Failed to load profile: $e';
//     } finally {
//       _isLoading = false;
//       notifyListeners();
//     }
//   }

//   Future<void> updateProfile(Map<String, dynamic> data) async {
//     if (_profile == null) return;

//     _isLoading = true;
//     notifyListeners();

//     try {
//       final updatedData = await ProfileService.updateStudentProfile(
//         _profile!.matricule,
//         data,
//       );
//       _profile = StudentProfile.fromJson(updatedData);
//     } catch (e) {
//       _errorMessage = 'Failed to update profile: $e';
//       rethrow;
//     } finally {
//       _isLoading = false;
//       notifyListeners();
//     }
//   }

//   void clearProfile() {
//     _profile = null;
//     _errorMessage = '';
//     notifyListeners();
//   }
// }