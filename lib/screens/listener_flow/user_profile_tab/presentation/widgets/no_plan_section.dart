import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import '../../../../../core/utils/app_text_styles.dart';

class NoPlanSection extends StatelessWidget {
  const NoPlanSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 40),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xff1e1e1e) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: isDark ? Colors.grey.shade800 : Colors.grey.shade100),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? Colors.black.withValues(alpha: 0.3) : Colors.grey.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.bookmark_add_outlined,
              size: 50,
              color: isDark ? Colors.grey.shade600 : Colors.grey.shade300,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            AppTexts.noActivePlans,
            style: (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black).copyWith(
              color: isDark ? Colors.white70 : Colors.grey.shade700,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppTexts.browsePodcastsAddPlan,
            textAlign: TextAlign.center,
            style: (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black).copyWith(
              color: isDark ? Colors.white54 : Colors.grey,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
