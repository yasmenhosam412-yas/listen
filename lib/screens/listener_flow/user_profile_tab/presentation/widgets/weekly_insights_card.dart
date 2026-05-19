import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import '../../../user_home_tab/data/models/user_progress_model.dart';
import 'section_header.dart';

class WeeklyInsightsCard extends StatelessWidget {
  final List<UserProgressModel>? completedEpisodes;
  final int inProgressCount;
  final VoidCallback? onContinueListening;

  const WeeklyInsightsCard({
    super.key,
    required this.completedEpisodes,
    required this.inProgressCount,
    this.onContinueListening,
  });

  int _episodesThisWeek() {
    final list = completedEpisodes;
    if (list == null || list.isEmpty) return 0;
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeek = DateTime(weekStart.year, weekStart.month, weekStart.day);
    return list.where((e) {
      final at = e.updatedAt;
      if (at == null) return false;
      return !at.isBefore(startOfWeek);
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? Colors.grey.shade800 : Colors.grey.shade200;
    final weekCount = _episodesThisWeek();
    final totalCompleted = completedEpisodes?.length ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: AppTexts.weeklyInsights),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xff252525), const Color(0xff1a1a1a)]
                  : [AppColors.primary2.withValues(alpha: 0.08), Colors.white],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _InsightTile(
                      icon: Icons.calendar_today_rounded,
                      label: AppTexts.insightsThisWeek,
                      value: '$weekCount',
                      accent: AppColors.primary2,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InsightTile(
                      icon: Icons.check_circle_outline_rounded,
                      label: AppTexts.insightsAllTime,
                      value: '$totalCompleted',
                      accent: Colors.green,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InsightTile(
                      icon: Icons.headphones_rounded,
                      label: AppTexts.inProgress,
                      value: '$inProgressCount',
                      accent: Colors.blueAccent,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
              if (inProgressCount > 0 && onContinueListening != null) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onContinueListening,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary2,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 22),
                    label: Text(
                      AppTexts.continueListening,
                      style: AppTextStyles.font14White.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _InsightTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final bool isDark;

  const _InsightTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.grey.shade200,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: (isDark ? AppTextStyles.font16White : AppTextStyles.font16Black)
                .copyWith(fontWeight: FontWeight.bold, fontSize: 20),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white54 : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }
}
