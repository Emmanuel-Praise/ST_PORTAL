// VERSION 4: Responsive quick actions with logo support
import 'package:catuc/catuc_AI/ai_selection_screen.dart';
import 'package:catuc/student/screens/studpage/report_screen.dart';
import 'package:catuc/student/screens/studpage/timetable_screen.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';

class QuickActions extends StatelessWidget {
  final bool hasPendingReports;

  const QuickActions({
    super.key,
    this.hasPendingReports = false,
  });

  Widget responsiveActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool showBadge = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    // Calculate button dimensions based on screen size
    final double buttonWidth = isMobile ? (screenWidth - 48) / 4 : 150;
    final double buttonHeight = isMobile ? 90 : 110;
    final double iconSize = isMobile ? 18 : 20;
    final double fontSize = isMobile ? 10 : 12;

    return SizedBox(
      width: buttonWidth,
      height: buttonHeight,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: EdgeInsets.all(isMobile ? 8 : 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withOpacity(0.3),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.1),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: isMobile ? 32 : 40,
                    height: isMobile ? 32 : 40,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: color.withOpacity(0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      icon,
                      size: iconSize,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              if (showBadge)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 251, 255, 0),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? Colors.grey[800]! : Colors.white,
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.circle,
                      size: 6,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 4 : 12,
        vertical: 8,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Fees Button
          responsiveActionButton(
            context,
            icon: Icons.payment,
            label: 'Fees',
            color: AppColors.primaryBlue,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Fees feature coming soon'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),

          // CATUC AI Button
          responsiveActionButton(
            context,
            icon: Icons.smart_toy,
            label: 'CATUC AI',
            color: const Color.fromARGB(255, 220, 243, 11),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AISelectionScreen(),
                ),
              );
            },
          ),

          // Report Button
          responsiveActionButton(
            context,
            icon: Icons.report,
            label: 'Report',
            color: hasPendingReports
                ? const Color.fromARGB(255, 0, 68, 255)
                : const Color.fromARGB(255, 180, 151, 248),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ReportScreen(),
                ),
              );
            },
            showBadge: hasPendingReports,
          ),

          // Timetable Button
          responsiveActionButton(
            context,
            icon: Icons.schedule,
            label: 'Timetable',
            color: const Color.fromARGB(255, 237, 253, 4),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const TimetableScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
