// lib/registrar/screens/layout/registrar_layout.dart - SIMPLIFIED VERSION - FIXED
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';

class RegistrarLayout extends StatelessWidget {
  final String title;
  final Widget child;
  final int currentScreenIndex;
  final Function(int) onScreenChange;
  final List<Widget>? actions;

  const RegistrarLayout({
    super.key,
    required this.title,
    required this.child,
    required this.currentScreenIndex,
    required this.onScreenChange,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header - Only show on desktop since mobile has app bar
        if (!isMobile)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.lightTextPrimary,
                      ),
                    ),
                    if (actions != null)
                      Wrap(
                        spacing: 8,
                        children: actions!,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildScreenTabs(),
              ],
            ),
          ),
        
        // Main content - Use Expanded with bounded constraints
        Expanded(
          child: Container(
            constraints: BoxConstraints(
              minHeight: 400, // Ensure minimum height
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(isMobile ? 8 : 12),
                child: child,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScreenTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildTabItem('Dashboard', 0),
          _buildTabItem('Requests', 1),
          _buildTabItem('Data Management', 2),
        ],
      ),
    );
  }

  Widget _buildTabItem(String label, int index) {
    final isSelected = currentScreenIndex == index;
    
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: () => onScreenChange(index),
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSelected ? AppColors.primaryBlue : Colors.grey.shade300,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isSelected ? Colors.white : AppColors.lightTextSecondary,
            ),
          ),
        ),
      ),
    );
  }
}