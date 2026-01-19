// screens/teacher/teacher_edit_profile.dart - SIMPLE VERSION
import 'package:catuc/teacher/serivices/profile_api_service.dart';
import 'package:flutter/material.dart';


class TeacherEditProfile extends StatefulWidget {
  final String teacherId;
  final Map<String, dynamic> teacher;
  final Map<String, dynamic> profile;

  const TeacherEditProfile({
    super.key,
    required this.teacherId,
    required this.teacher,
    required this.profile,
  });

  @override
  State<TeacherEditProfile> createState() => _TeacherEditProfileState();
}

class _TeacherEditProfileState extends State<TeacherEditProfile> {
  final ProfileApiService _apiService = ProfileApiService();
  
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _officeHoursController;
  late TextEditingController _bioController;
  
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController(text: widget.teacher['first_name']);
    _lastNameController = TextEditingController(text: widget.teacher['last_name']);
    _emailController = TextEditingController(text: widget.teacher['email']);
    _phoneController = TextEditingController(text: widget.teacher['phone']);
    _officeHoursController = TextEditingController(text: widget.profile['office_hours']);
    _bioController = TextEditingController(text: widget.profile['bio']);
  }

  Future<void> _saveProfile() async {
    setState(() {
      _saving = true;
    });

    try {
      final data = {
        'first_name': _firstNameController.text,
        'last_name': _lastNameController.text,
        'email': _emailController.text,
        'phone': _phoneController.text,
        'office_hours': _officeHoursController.text,
        'bio': _bioController.text,
      };

      final result = await _apiService.updateTeacherProfile(widget.teacherId, data);
      
      if (result['success']) {
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${result['error']}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() {
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(),
            )
          else
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveProfile,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // First Name
            TextField(
              controller: _firstNameController,
              decoration: const InputDecoration(
                labelText: 'First Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            
            // Last Name
            TextField(
              controller: _lastNameController,
              decoration: const InputDecoration(
                labelText: 'Last Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            
            // Email
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            
            // Phone
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Phone',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            
            // Office Hours
            TextField(
              controller: _officeHoursController,
              decoration: const InputDecoration(
                labelText: 'Office Hours',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            
            // Bio
            TextField(
              controller: _bioController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Bio',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            
            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _saveProfile,
                child: _saving
                    ? const CircularProgressIndicator()
                    : const Text('Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}