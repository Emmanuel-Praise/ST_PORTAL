import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/registrar/models/student.dart';
import 'package:catuc/registrar/models/teacher.dart';
import 'package:catuc/registrar/models/dean.dart';

class DataManagementView extends StatelessWidget {
  final String selectedCategory;
  final List<bool> selectedItems;
  final bool selectAll;
  final bool isLoading;
  final List<Student> students;
  final List<Teacher> teachers;
  final List<Dean> deans;
  final double mobileBreakpoint;
  final Function(bool) toggleSelectAll;
  final Function(int, bool) toggleItemSelection;
  final Function(int) editData;
  final Function(int) deleteData;
  final int Function() getSelectedCount;
  final VoidCallback openGroupLevelEditDialog;
  final Widget Function() buildSelectionInfo;

  const DataManagementView({
    super.key,
    required this.selectedCategory,
    required this.selectedItems,
    required this.selectAll,
    required this.isLoading,
    required this.students,
    required this.teachers,
    required this.deans,
    required this.mobileBreakpoint,
    required this.toggleSelectAll,
    required this.toggleItemSelection,
    required this.editData,
    required this.deleteData,
    required this.getSelectedCount,
    required this.openGroupLevelEditDialog,
    required this.buildSelectionInfo,
  });

  List<dynamic> _getCurrentData() {
    switch (selectedCategory) {
      case 'student':
        return students;
      case 'teacher':
        return teachers;
      case 'dean':
        return deans;
      default:
        return [];
    }
  }

  List<String> _getTableColumns() {
    switch (selectedCategory) {
      case 'student':
        return [
          'Matricule',
          'Name',
          'Email',
          'Phone',
          'Faculty',
          'Dept',
          'Level',
        ];
      case 'teacher':
        return ['Teacher ID', 'Name', 'Email', 'Phone', 'Faculty', 'Dept'];
      case 'dean':
        return ['Dean ID', 'Name', 'Email', 'Phone', 'Faculty', 'Office'];
      default:
        return [];
    }
  }

  List<String?> _getTableRowData(int index) {
    final data = _getCurrentData();
    switch (selectedCategory) {
      case 'student':
        if (index >= data.length) return List.filled(7, '');
        Student student = data[index] as Student;
        return [
          student.matricule,
          student.fullName,
          student.email,
          student.phone,
          student.faculty,
          student.department,
          student.level,
        ];
      case 'teacher':
        if (index >= data.length) return List.filled(6, '');
        Teacher teacher = data[index] as Teacher;
        return [
          teacher.teacherId,
          teacher.fullName,
          teacher.email,
          teacher.phone,
          teacher.faculty,
          teacher.department,
        ];
      case 'dean':
        if (index >= data.length) return List.filled(6, '');
        Dean dean = data[index] as Dean;
        return [
          dean.deanId,
          dean.fullName,
          dean.email,
          dean.phone,
          dean.faculty,
          dean.faculty, // Using faculty as office for now
        ];
      default:
        return [];
    }
  }

  Widget _buildDataTable(BuildContext context) {
    final data = _getCurrentData();
    final columns = _getTableColumns();
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < mobileBreakpoint;

    if (isMobile) {
      return _buildMobileListView(data);
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                if (selectedCategory == 'student')
                  SizedBox(
                    width: 40,
                    child: Checkbox(
                      value: selectAll,
                      onChanged: (value) => toggleSelectAll(value ?? false),
                    ),
                  ),
                SizedBox(
                  width: selectedCategory == 'student' ? 10 : 50,
                  child: Text(
                    '#',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                ...columns.map(
                  (col) => Expanded(
                    flex: col == 'Name' || col == 'Email' ? 2 : 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        col,
                        style: TextStyle(fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 100,
                  child: Text(
                    'Actions',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : data.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.data_usage,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No ${selectedCategory}s found',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Add a new $selectedCategory or check your connection',
                          style: TextStyle(color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: data.length,
                    itemBuilder: (context, index) {
                      List<String?> rowData = _getTableRowData(index);

                      return Container(
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Colors.grey.shade100),
                          ),
                          color:
                              index < selectedItems.length &&
                                  selectedItems[index]
                              ? Colors.blue.shade50
                              : Colors.transparent,
                        ),
                        child: Row(
                          children: [
                            if (selectedCategory == 'student')
                              SizedBox(
                                width: 40,
                                child: Checkbox(
                                  value: index < selectedItems.length
                                      ? selectedItems[index]
                                      : false,
                                  onChanged: (value) => toggleItemSelection(
                                    index,
                                    value ?? false,
                                  ),
                                ),
                              ),
                            SizedBox(
                              width: selectedCategory == 'student' ? 10 : 50,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: Text('${index + 1}'),
                              ),
                            ),
                            ...rowData.asMap().entries.map(
                              (entry) => Expanded(
                                flex: entry.key == 1 || entry.key == 2 ? 2 : 1,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                    horizontal: 8,
                                  ),
                                  child: Text(
                                    entry.value ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 100,
                              child: Row(
                                children: [
                                  IconButton(
                                    onPressed: () => editData(index),
                                    icon: Icon(
                                      Icons.edit,
                                      size: 18,
                                      color: AppColors.primaryBlue,
                                    ),
                                    tooltip: 'Edit',
                                  ),
                                  IconButton(
                                    onPressed: () => deleteData(index),
                                    icon: const Icon(
                                      Icons.delete,
                                      size: 18,
                                      color: Colors.red,
                                    ),
                                    tooltip: 'Delete',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileListView(List<dynamic> data) {
    return isLoading
        ? const Center(child: CircularProgressIndicator())
        : data.isEmpty
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.data_usage, size: 64, color: Colors.grey.shade400),
                SizedBox(height: 16),
                Text(
                  'No ${selectedCategory}s found',
                  style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                ),
                SizedBox(height: 8),
                Text(
                  'Add a new $selectedCategory or check your connection',
                  style: TextStyle(color: Colors.grey.shade500),
                ),
              ],
            ),
          )
        : ListView.builder(
            itemCount: data.length,
            itemBuilder: (context, index) {
              final item = data[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (selectedCategory == 'student')
                            Checkbox(
                              value: index < selectedItems.length
                                  ? selectedItems[index]
                                  : false,
                              onChanged: (value) =>
                                  toggleItemSelection(index, value ?? false),
                            ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _getMobileItemTitle(item),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  _getMobileItemSubtitle(item),
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                onPressed: () => editData(index),
                                icon: Icon(
                                  Icons.edit,
                                  size: 18,
                                  color: AppColors.primaryBlue,
                                ),
                              ),
                              IconButton(
                                onPressed: () => deleteData(index),
                                icon: const Icon(
                                  Icons.delete,
                                  size: 18,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Divider(height: 1),
                      SizedBox(height: 8),
                      _buildMobileItemDetails(item),
                    ],
                  ),
                ),
              );
            },
          );
  }

  String _getMobileItemTitle(dynamic item) {
    if (selectedCategory == 'student') {
      return (item as Student).fullName;
    } else if (selectedCategory == 'teacher') {
      return (item as Teacher).fullName;
    } else {
      return (item as Dean).fullName;
    }
  }

  String _getMobileItemSubtitle(dynamic item) {
    if (selectedCategory == 'student') {
      return (item as Student).matricule;
    } else if (selectedCategory == 'teacher') {
      return (item as Teacher).teacherId;
    } else {
      return (item as Dean).deanId;
    }
  }

  Widget _buildMobileItemDetails(dynamic item) {
    List<Widget> details = [];

    if (selectedCategory == 'student') {
      Student student = item as Student;
      details.addAll([
        _buildDetailRow('Email', student.email),
        _buildDetailRow('Phone', student.phone),
        _buildDetailRow('Faculty', student.faculty),
        _buildDetailRow('Department', student.department),
        _buildDetailRow('Level', student.level),
      ]);
    } else if (selectedCategory == 'teacher') {
      Teacher teacher = item as Teacher;
      details.addAll([
        _buildDetailRow('Email', teacher.email),
        _buildDetailRow('Phone', teacher.phone),
        _buildDetailRow('Faculty', teacher.faculty),
        _buildDetailRow('Department', teacher.department),
      ]);
    } else {
      Dean dean = item as Dean;
      details.addAll([
        _buildDetailRow('Email', dean.email),
        _buildDetailRow('Phone', dean.phone),
        _buildDetailRow('Faculty', dean.faculty),
      ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: details,
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: TextStyle(color: Colors.grey.shade800)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (selectedCategory == 'student') ...[buildSelectionInfo()],
        Expanded(child: _buildDataTable(context)),
      ],
    );
  }
}
