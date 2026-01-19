import 'package:flutter/material.dart';

class DataManagementForm extends StatelessWidget {
  final String selectedCategory;
  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final TextEditingController idController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController levelController;
  final TextEditingController officeController;
  final List<Map<String, dynamic>> faculties;
  final List<Map<String, dynamic>> departments;
  final List<Map<String, dynamic>> filteredDepartments;
  final String? selectedFacultyId;
  final String? selectedDepartmentId;
  final bool loadingFaculties;
  final bool loadingDepartments;
  final List<String> availableLevels;
  final Function(String?) onFacultySelected;
  final Function(String?) onDepartmentSelected;

  const DataManagementForm({
    super.key,
    required this.selectedCategory,
    required this.firstNameController,
    required this.lastNameController,
    required this.idController,
    required this.emailController,
    required this.phoneController,
    required this.levelController,
    required this.officeController,
    required this.faculties,
    required this.departments,
    required this.filteredDepartments,
    required this.selectedFacultyId,
    required this.selectedDepartmentId,
    required this.loadingFaculties,
    required this.loadingDepartments,
    required this.availableLevels,
    required this.onFacultySelected,
    required this.onDepartmentSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth > 500) {
              return Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: firstNameController,
                      decoration: const InputDecoration(
                        labelText: 'First Name',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.white,
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: lastNameController,
                      decoration: const InputDecoration(
                        labelText: 'Last Name',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.white,
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              );
            } else {
              return Column(
                children: [
                  TextField(
                    controller: firstNameController,
                    decoration: const InputDecoration(
                      labelText: 'First Name',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: lastNameController,
                    decoration: const InputDecoration(
                      labelText: 'Last Name',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                    ),
                  ),
                ],
              );
            }
          },
        ),

        const SizedBox(height: 10),

        TextField(
          controller: idController,
          decoration: InputDecoration(
            labelText: selectedCategory == 'student'
                ? 'Matricule'
                : selectedCategory == 'teacher'
                    ? 'Teacher ID'
                    : 'Dean ID',
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
            isDense: true,
          ),
        ),

        const SizedBox(height: 10),

        TextField(
          controller: emailController,
          decoration: const InputDecoration(
            labelText: 'Email',
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
            isDense: true,
          ),
        ),

        const SizedBox(height: 10),

        TextField(
          controller: phoneController,
          decoration: const InputDecoration(
            labelText: 'Phone',
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
            isDense: true,
          ),
        ),

        const SizedBox(height: 10),

        // FACULTY DROPDOWN
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Faculty *',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[700],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: loadingFaculties
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 8),
                          Text('Loading faculties...'),
                        ],
                      ),
                    )
                  : DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedFacultyId,
                        isExpanded: true,
                        hint: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text('Select Faculty'),
                        ),
                        items: [
                          DropdownMenuItem<String>(
                            value: null,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                'Select Faculty',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                          ),
                          ...faculties.map(
                            (faculty) => DropdownMenuItem<String>(
                              value: faculty['id'].toString(),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  faculty['name'] ?? 'Unknown Faculty',
                                ),
                              ),
                            ),
                          ),
                        ],
                        onChanged: onFacultySelected,
                      ),
                    ),
            ),
          ],
        ),

        // Only show department dropdown for students and teachers, not deans
        if (selectedCategory != 'dean') ...[
          const SizedBox(height: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Department *',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: selectedFacultyId == null
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 16,
                        ),
                        child: Text(
                          'Select a faculty first',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      )
                    : loadingDepartments
                        ? Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 16,
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                ),
                                SizedBox(width: 8),
                                Text('Loading departments...'),
                              ],
                            ),
                          )
                        : DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: selectedDepartmentId,
                              isExpanded: true,
                              hint: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  filteredDepartments.isEmpty
                                      ? 'No departments available'
                                      : 'Select Department',
                                ),
                              ),
                              items: [
                                DropdownMenuItem<String>(
                                  value: null,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Text(
                                      'Select Department',
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  ),
                                ),
                                ...filteredDepartments.map(
                                  (dept) => DropdownMenuItem<String>(
                                    value: dept['id'].toString(),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: Text(
                                        dept['name'] ?? 'Unknown Department',
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: filteredDepartments.isEmpty
                                  ? null
                                  : onDepartmentSelected,
                            ),
                          ),
              ),
            ],
          ),
        ],

        if (selectedCategory == 'student') ...[
          const SizedBox(height: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Level',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: levelController.text.isNotEmpty
                        ? levelController.text
                        : null,
                    isExpanded: true,
                    hint: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('Select Level'),
                    ),
                    items: [
                      DropdownMenuItem<String>(
                        value: null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'Select Level',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      ),
                      ...availableLevels
                          .map(
                            (level) => DropdownMenuItem<String>(
                              value: level,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text('Level $level'),
                              ),
                            ),
                          )
                          .toList(), // ADD .toList() HERE
                    ],
                    onChanged: (value) {
                      // This will update the controller
                      levelController.text = value ?? '';
                      // Force the form to rebuild
                      (context as Element).markNeedsBuild();
                    },
                  ),
                ),
              ),
            ],
          ),
        ],

        if (selectedCategory == 'dean') ...[
          const SizedBox(height: 10),
          TextField(
            controller: officeController,
            decoration: const InputDecoration(
              labelText: 'Office',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
            ),
          ),
        ],
      ],
    );
  }
}
