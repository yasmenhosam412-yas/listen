import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/paddings.dart';

class SectionTitle extends StatelessWidget {
  final String text;

  const SectionTitle({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppPadding.medium,
        vertical: AppPadding.small,
      ),
      padding: const EdgeInsets.all(AppPadding.medium),
      decoration: BoxDecoration(
        color: isDark ? AppColors.purple.withValues(alpha: 0.2) : AppColors.purple.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: AppColors.purple.withValues(alpha: 0.3), width: 1),
      ),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: (isDark ? AppTextStyles.font16White : AppTextStyles.font16Black).copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : AppColors.purple,
          ),
        ),
      ),
    );
  }
}
