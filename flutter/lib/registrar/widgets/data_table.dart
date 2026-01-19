// lib/registrar/widgets/data_table.dart
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';

class CustomDataTable extends StatelessWidget {
  final List<String> columns;
  final List<List<String>> rows;
  final List<double>? columnWidths;
  final bool showCheckboxes;
  final List<bool>? selectedRows;
  final void Function(int)? onRowSelect;
  final void Function(int)? onEdit;
  final void Function(int)? onDelete;
  final String? emptyMessage;

  const CustomDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.columnWidths,
    this.showCheckboxes = false,
    this.selectedRows,
    this.onRowSelect,
    this.onEdit,
    this.onDelete,
    this.emptyMessage = 'No data available',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            child: Row(
              children: [
                if (showCheckboxes)
                  SizedBox(
                    width: 60,
                    child: Checkbox(
                      value: false,
                      onChanged: (value) {},
                    ),
                  ),
                ...List.generate(columns.length, (index) {
                  return Expanded(
                    flex: columnWidths != null && index < columnWidths!.length
                        ? (columnWidths![index] * 100).toInt()
                        : 1,
                    child: Text(
                      columns[index],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.lightTextPrimary,
                      ),
                    ),
                  );
                }),
                if (onEdit != null || onDelete != null)
                  const SizedBox(width: 80),
              ],
            ),
          ),

          // Table Body
          rows.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: rows.length,
                  itemBuilder: (context, rowIndex) {
                    return Container(
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: rowIndex < rows.length - 1
                                ? Colors.grey.shade100
                                : Colors.transparent,
                          ),
                        ),
                      ),
                      child: Material(
                        color: rowIndex % 2 == 0
                            ? Colors.white
                            : Colors.grey.shade50,
                        child: InkWell(
                          onTap: onRowSelect != null
                              ? () => onRowSelect!(rowIndex)
                              : null,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                            child: Row(
                              children: [
                                if (showCheckboxes)
                                  SizedBox(
                                    width: 60,
                                    child: Checkbox(
                                      value: selectedRows != null &&
                                              rowIndex < selectedRows!.length
                                          ? selectedRows![rowIndex]
                                          : false,
                                      onChanged: (value) {},
                                    ),
                                  ),
                                ...List.generate(rows[rowIndex].length, (colIndex) {
                                  return Expanded(
                                    flex: columnWidths != null &&
                                            colIndex < columnWidths!.length
                                        ? (columnWidths![colIndex] * 100).toInt()
                                        : 1,
                                    child: Text(
                                      rows[rowIndex][colIndex],
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.lightTextPrimary,
                                      ),
                                    ),
                                  );
                                }),
                                if (onEdit != null || onDelete != null)
                                  SizedBox(
                                    width: 80,
                                    child: Row(
                                      children: [
                                        if (onEdit != null)
                                          IconButton(
                                            onPressed: () => onEdit!(rowIndex),
                                            icon: Icon(
                                              Icons.edit_outlined,
                                              size: 18,
                                              color: AppColors.primaryBlue,
                                            ),
                                            tooltip: 'Edit',
                                          ),
                                        if (onDelete != null)
                                          IconButton(
                                            onPressed: () => onDelete!(rowIndex),
                                            icon: const Icon(
                                              Icons.delete_outline,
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
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          Icon(
            Icons.data_exploration_outlined,
            size: 60,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            emptyMessage!,
            style: TextStyle(
              fontSize: 16,
              color: AppColors.lightTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}