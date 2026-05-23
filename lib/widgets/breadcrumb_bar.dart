import 'package:flutter/material.dart';
import '../models/group.dart';
import '../theme/app_theme.dart';

/// Horizontal breadcrumb navigation bar.
class BreadcrumbBar extends StatelessWidget {
  final List<Group> breadcrumbs;
  final VoidCallback onHomeTap;
  final void Function(int index) onCrumbTap;

  const BreadcrumbBar({
    super.key,
    required this.breadcrumbs,
    required this.onHomeTap,
    required this.onCrumbTap,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          GestureDetector(
            onTap: onHomeTap,
            child: Text(
              'Home',
              style: TextStyle(
                color: breadcrumbs.isEmpty
                    ? AppColors.accent
                    : AppColors.textSecondary,
                fontWeight: breadcrumbs.isEmpty
                    ? FontWeight.w600
                    : FontWeight.w400,
                fontSize: 15,
              ),
            ),
          ),
          ...List.generate(breadcrumbs.length, (index) {
            final isLast = index == breadcrumbs.length - 1;
            return Row(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                ),
                GestureDetector(
                  onTap: () => onCrumbTap(index),
                  child: Text(
                    breadcrumbs[index].name,
                    style: TextStyle(
                      color: isLast
                          ? AppColors.accent
                          : AppColors.textSecondary,
                      fontWeight: isLast
                          ? FontWeight.w600
                          : FontWeight.w400,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
