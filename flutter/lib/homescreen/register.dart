import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import './utils/helpers.dart';
import './widgets/custom_field.dart';
import './widgets/custom_button.dart';
import './models/student.dart';
import './services/api.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _matriculeController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Dropdown values
  String? _selectedGender;
  String? _selectedFaculty;
  String? _selectedDepartment;
  String? _selectedLevel;

  // State
  bool _isOldStudent = true;
  bool _isLoading = false;
  bool _isVerifying = false;
  bool _matriculeExists = false;
  bool _matriculeRegistered = false;
  bool _showConfirmation = false;
  bool _isLoadingFaculties = false;
  bool _isLoadingDepartments = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Lists for dropdowns
  List<Map<String, dynamic>> _faculties = [];
  List<Map<String, dynamic>> _departments = [];

  final List<Map<String, String>> _genderOptions = [
    {'value': 'M', 'label': 'Male'},
    {'value': 'F', 'label': 'Female'},
  ];

  final List<Map<String, String>> _levelOptions = [
    {'value': '100', 'label': 'Level 100'},
    {'value': '200', 'label': 'Level 200'},
    {'value': '300', 'label': 'Level 300'},
    {'value': '400', 'label': 'Level 400'},
    {'value': '500', 'label': 'Level 500'},
  ];

  @override
  void initState() {
    super.initState();
    _loadFaculties();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (args != null && args['type'] == 'new') {
        setState(() {
          _isOldStudent = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _matriculeController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadFaculties() async {
    setState(() => _isLoadingFaculties = true);
    try {
      final faculties = await ApiService.getFaculties();
      setState(() {
        _faculties = faculties;
        _isLoadingFaculties = false;
      });
    } catch (e) {
      setState(() => _isLoadingFaculties = false);
    }
  }

  Future<void> _loadDepartments(String facultyId) async {
    if (facultyId.isEmpty) return;

    setState(() {
      _isLoadingDepartments = true;
      _departments = [];
      _selectedDepartment = null;
    });
    
    try {
      final departments = await ApiService.getDepartments(facultyId);
      setState(() {
        _departments = departments;
        _isLoadingDepartments = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingDepartments = false;
      });
    }
  }

  Future<void> _verifyMatricule() async {
    final matricule = _matriculeController.text.trim().toUpperCase();
    if (matricule.isEmpty) {
      Helpers.showSnackBar(context, 'Please enter a matricule number', isError: true);
      return;
    }

    setState(() => _isVerifying = true);

    final verificationResult = await ApiService.checkMatricule(matricule);

    setState(() {
      _isVerifying = false;
      _matriculeExists = verificationResult['exists'] ?? false;
      _matriculeRegistered = verificationResult['registered'] ?? false;
    });

    if (verificationResult['success'] == true) {
      if (_matriculeExists && !_matriculeRegistered) {
        Helpers.showSnackBar(context, 'Matricule verified successfully!');
      } else if (_matriculeRegistered) {
        Helpers.showSnackBar(context,
            'This matricule is already registered. Please login instead.',
            isError: true);
      } else {
        Helpers.showSnackBar(context,
            'Matricule not pre-registered. Your request will need admin approval.');
      }
    } else {
      Helpers.showSnackBar(
          context, verificationResult['error'] ?? 'Verification failed',
          isError: true);
    }
  }

void _submitRegistration() {
  if (_formKey.currentState!.validate()) {
    // Validate all required fields
    if (_selectedGender == null) {
      Helpers.showSnackBar(context, 'Please select your gender', isError: true);
      return;
    }

    if (_selectedFaculty == null) {
      Helpers.showSnackBar(context, 'Please select your faculty', isError: true);
      return;
    }

    if (_selectedDepartment == null) {
      Helpers.showSnackBar(context, 'Please select your department', isError: true);
      return;
    }

    if (_selectedLevel == null) {
      Helpers.showSnackBar(context, 'Please select your level', isError: true);
      return;
    }

    // Only require matricule for old students
    if (_isOldStudent) {
      if (_matriculeController.text.isEmpty) {
        Helpers.showSnackBar(context, 'Matricule is required for old students', isError: true);
        return;
      }
      
      if (_matriculeRegistered) {
        Helpers.showSnackBar(
            context, 'This matricule is already registered. Please login.',
            isError: true);
        return;
      }
    }

    // Validate passwords match
    if (_passwordController.text != _confirmPasswordController.text) {
      Helpers.showSnackBar(context, 'Passwords do not match', isError: true);
      return;
    }

    // Validate password strength
    if (_passwordController.text.length < 6) {
      Helpers.showSnackBar(context, 'Password must be at least 6 characters',
          isError: true);
      return;
    }

    setState(() {
      _showConfirmation = true;
    });
  }
}

  Future<void> _confirmRegistration() async {
    setState(() => _isLoading = true);

    final student = Student(
      matricule: _matriculeController.text.trim().toUpperCase(),
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      fullName: _fullNameController.text.trim(),
      gender: _selectedGender!,
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      address: _addressController.text.trim(),
      faculty: _selectedFaculty!,
      department: _selectedDepartment!,
      level: _selectedLevel!,
      password: _passwordController.text,
      confirmPassword: _confirmPasswordController.text,
      registrationType: _isOldStudent ? 'old' : 'new',
    );

    final result = await ApiService.registerStudent(student);

    setState(() => _isLoading = false);

    if (result['success'] == true) {
      final status = result['status'];
      final message = result['message'] ?? 'Registration submitted successfully';

      Helpers.showSnackBar(context, message);
      _clearForm();

      if (status == 'AUTO_APPROVED') {
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/login',
          (route) => false,
          arguments: {
            'message':
                'Registration successful! You can now login with your credentials.',
            'matricule': result['matricule'] ?? student.matricule,
          },
        );
      } else {
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/login',
          (route) => false,
          arguments: {
            'message':
                'Registration submitted! Please wait for admin approval. You will receive an email when approved.',
            'matricule': result['matricule'] ?? student.matricule,
          },
        );
      }
    } else {
      Helpers.showSnackBar(context, result['message'] ?? 'Registration failed',
          isError: true);
      setState(() {
        _showConfirmation = false;
      });
    }
  }

  void _clearForm() {
    _matriculeController.clear();
    _firstNameController.clear();
    _lastNameController.clear();
    _fullNameController.clear();
    _emailController.clear();
    _phoneController.clear();
    _addressController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();

    setState(() {
      _selectedGender = null;
      _selectedFaculty = null;
      _selectedDepartment = null;
      _selectedLevel = null;
      _matriculeExists = false;
      _matriculeRegistered = false;
      _departments = [];
    });
  }

  void _cancelConfirmation() {
    setState(() {
      _showConfirmation = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isOldStudent ? 'Old Student Registration' : 'New Student Registration',
          style: const TextStyle(fontSize: 18),
        ),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          // Centered Content
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Student Type Indicator
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: _isOldStudent
                              ? AppColors.primaryBlue.withOpacity(0.1)
                              : Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _isOldStudent ? AppColors.primaryBlue : Colors.green,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Registration Type:',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: _isOldStudent ? AppColors.primaryBlue : Colors.green,
                              ),
                            ),
                            Text(
                              _isOldStudent ? 'OLD STUDENT' : 'NEW STUDENT',
                              style: TextStyle(
                                color: _isOldStudent ? AppColors.primaryBlue : Colors.green,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Information Banner
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.primaryBlue.withOpacity(0.2),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: AppColors.primaryBlue,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _isOldStudent
                                    ? 'Fill details exactly as on school records. Pre-registered matricules will be auto-approved.'
                                    : 'All new students require admin approval.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Matricule Row (only for old students)
                      if (_isOldStudent) ...[
                        Text(
                          'Matricule Number*',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _matriculeController,
                                decoration: InputDecoration(
                                  hintText: 'e.g., FE20A123',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                ),
                                textCapitalization: TextCapitalization.characters,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Matricule is required';
                                  }
                                  if (value.length < 3) {
                                    return 'Matricule is too short';
                                  }
                                  if (_matriculeRegistered) {
                                    return 'Matricule already registered';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _verifyMatricule,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _matriculeExists
                                      ? Colors.green
                                      : AppColors.primaryBlue,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                ),
                                child: _isVerifying
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation(Colors.white),
                                        ),
                                      )
                                    : const Text('Verify'),
                              ),
                            ),
                          ],
                        ),
                        if (_matriculeExists && !_matriculeRegistered)
                          Padding(
                            padding: const EdgeInsets.only(top: 4, bottom: 8, left: 4),
                            child: Row(
                              children: [
                                const Icon(Icons.verified, color: Colors.green, size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  'Matricule verified',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (_matriculeRegistered)
                          Padding(
                            padding: const EdgeInsets.only(top: 4, bottom: 16, left: 4),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline, color: Colors.red, size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  'Already registered - Please login',
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],

                      const SizedBox(height: 16),

                      // Name Fields
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _firstNameController,
                              decoration: InputDecoration(
                                labelText: 'First Name*',
                                hintText: 'Enter first name',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'First name is required';
                                }
                                if (value.length < 2) {
                                  return 'First name is too short';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _lastNameController,
                              decoration: InputDecoration(
                                labelText: 'Last Name*',
                                hintText: 'Enter last name',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Last name is required';
                                }
                                if (value.length < 2) {
                                  return 'Last name is too short';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Full Name
                      TextFormField(
                        controller: _fullNameController,
                        decoration: InputDecoration(
                          labelText: 'Full Name (as on birth certificate)*',
                          hintText: 'Enter full name exactly as on birth certificate',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Full name is required';
                          }
                          if (value.length < 5) {
                            return 'Please enter complete full name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Gender Dropdown
                      DropdownButtonFormField<String>(
                        value: _selectedGender,
                        decoration: InputDecoration(
                          labelText: 'Gender*',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        items: _genderOptions.map((option) {
                          return DropdownMenuItem<String>(
                            value: option['value'],
                            child: Text(option['label']!),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedGender = value;
                          });
                        },
                        validator: (value) {
                          if (value == null) {
                            return 'Please select gender';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Email
                      TextFormField(
                        controller: _emailController,
                        decoration: InputDecoration(
                          labelText: 'Email Address*',
                          hintText: 'student@example.com',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Email is required';
                          }
                          if (!Helpers.isValidEmail(value)) {
                            return 'Please enter a valid email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Phone
                      TextFormField(
                        controller: _phoneController,
                        decoration: InputDecoration(
                          labelText: 'Phone Number*',
                          hintText: 'e.g., 670123456',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        keyboardType: TextInputType.phone,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Phone number is required';
                          }
                          if (!Helpers.isValidPhone(value)) {
                            return 'Enter valid phone number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Address
                      TextFormField(
                        controller: _addressController,
                        decoration: InputDecoration(
                          labelText: 'Address*',
                          hintText: 'Enter your complete address',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        maxLines: 2,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Address is required';
                          }
                          if (value.length < 10) {
                            return 'Enter complete address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Faculty Dropdown
                      DropdownButtonFormField<String>(
                        value: _selectedFaculty,
                        decoration: InputDecoration(
                          labelText: 'Faculty*',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          suffixIcon: _isLoadingFaculties
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                )
                              : null,
                        ),
                        items: _faculties.map((faculty) {
                          return DropdownMenuItem<String>(
                            value: faculty['id'].toString(),
                            child: Text(faculty['name'] ?? ''),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedFaculty = value;
                            _selectedDepartment = null;
                            if (value != null) {
                              _loadDepartments(value);
                            }
                          });
                        },
                        validator: (value) {
                          if (value == null) {
                            return 'Please select faculty';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Department Dropdown
                      DropdownButtonFormField<String>(
                        value: _selectedDepartment,
                        decoration: InputDecoration(
                          labelText: 'Department*',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          suffixIcon: _isLoadingDepartments
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                )
                              : null,
                        ),
                        items: _departments.map((dept) {
                          return DropdownMenuItem<String>(
                            value: dept['id'].toString(),
                            child: Text(dept['name'] ?? ''),
                          );
                        }).toList(),
                        onChanged: _selectedFaculty == null
                            ? null
                            : (value) {
                                setState(() {
                                  _selectedDepartment = value;
                                });
                              },
                        validator: (value) {
                          if (value == null) {
                            return 'Please select department';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Level Dropdown
                      DropdownButtonFormField<String>(
                        value: _selectedLevel,
                        decoration: InputDecoration(
                          labelText: 'Level*',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        items: _levelOptions.map((level) {
                          return DropdownMenuItem<String>(
                            value: level['value'],
                            child: Text(level['label']!),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedLevel = value;
                          });
                        },
                        validator: (value) {
                          if (value == null) {
                            return 'Please select level';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Password
                      TextFormField(
                        controller: _passwordController,
                        decoration: InputDecoration(
                          labelText: 'Password*',
                          hintText: 'Enter your password',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Colors.grey[600],
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                        obscureText: _obscurePassword,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Password is required';
                          }
                          if (value.length < 6) {
                            return 'At least 6 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Confirm Password
                      TextFormField(
                        controller: _confirmPasswordController,
                        decoration: InputDecoration(
                          labelText: 'Confirm Password*',
                          hintText: 'Confirm your password',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirmPassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Colors.grey[600],
                            ),
                            onPressed: () {
                              setState(() {
                                _obscureConfirmPassword = !_obscureConfirmPassword;
                              });
                            },
                          ),
                        ),
                        obscureText: _obscureConfirmPassword,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please confirm password';
                          }
                          if (value != _passwordController.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 30),

                      // Terms and Conditions
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.security,
                              color: AppColors.primaryBlue,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'By registering, you agree that all information provided is accurate and complete. Once submitted, details cannot be changed.',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Submit Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _submitRegistration,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(Colors.white),
                                  ),
                                )
                              : const Text(
                                  'Submit Registration',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Switch Registration Type
                      Center(
                        child: TextButton(
                          onPressed: () {
                            setState(() {
                              _isOldStudent = !_isOldStudent;
                              _matriculeExists = false;
                              _matriculeRegistered = false;
                              _matriculeController.clear();
                            });
                          },
                          child: Text(
                            _isOldStudent
                                ? 'Register as New Student instead'
                                : 'Register as Old Student instead',
                            style: TextStyle(
                              color: AppColors.primaryBlue,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),

                      // Back Button
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            '← Back to Welcome',
                            style: TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ),
          ),
          
          // Confirmation Dialog
          if (_showConfirmation)
            ModalBarrier(
              color: Colors.black.withOpacity(0.5),
              dismissible: false,
            ),
          if (_showConfirmation)
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: _buildConfirmationDialog(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildConfirmationDialog() {
    final facultyName = _faculties.firstWhere(
      (f) => f['id'].toString() == _selectedFaculty,
      orElse: () => {'name': 'Unknown'},
    )['name'];

    final departmentName = _departments.firstWhere(
      (d) => d['id'].toString() == _selectedDepartment,
      orElse: () => {'name': 'Unknown'},
    )['name'];

    final levelLabel = _levelOptions.firstWhere(
      (l) => l['value'] == _selectedLevel,
      orElse: () => {'label': 'Unknown'},
    )['label'];

    final registrationStatus = _matriculeExists
        ? 'Auto-Approved (will receive welcome email)'
        : 'Pending Admin Approval';

    return Material(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified, color: Colors.white, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Confirm Registration',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Content
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Please review your information carefully:',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  _buildConfirmationRow('Registration Type', _isOldStudent ? 'Old Student' : 'New Student'),
                  
                  if (_isOldStudent)
                    _buildConfirmationRow('Matricule', _matriculeController.text.toUpperCase()),
                  
                  _buildConfirmationRow('First Name', _firstNameController.text),
                  _buildConfirmationRow('Last Name', _lastNameController.text),
                  _buildConfirmationRow('Full Name', _fullNameController.text),
                  _buildConfirmationRow('Gender', _selectedGender == 'M' ? 'Male' : 'Female'),
                  _buildConfirmationRow('Email', _emailController.text),
                  _buildConfirmationRow('Phone', _phoneController.text),
                  _buildConfirmationRow('Faculty', facultyName.toString()),
                  _buildConfirmationRow('Department', departmentName.toString()),
                  _buildConfirmationRow('Level', levelLabel.toString()),
                  
                  const SizedBox(height: 20),
                  
                  // Important Notes
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.warning_amber,
                              color: Colors.orange,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Important:',
                              style: TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '• Status: $registrationStatus',
                          style: const TextStyle(
                            color: Colors.orange,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          '• Details cannot be changed after submission',
                          style: TextStyle(
                            color: Colors.orange,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // Actions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: Colors.grey[300]!,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _cancelConfirmation,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _confirmRegistration,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Confirm & Submit'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfirmationRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13,
                color: Colors.grey,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ));
  }
}