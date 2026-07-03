import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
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
    final weekCount = _episodesThisWeek();
    final totalCompleted = completedEpisodes?.length ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: AppTexts.weeklyInsights),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: HomePageTheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: HomePageTheme.hairline),
            boxShadow: HomePageTheme.cardShadow,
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
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _InsightTile(
                      icon: Icons.check_circle_outline_rounded,
                      label: AppTexts.insightsAllTime,
                      value: '$totalCompleted',
                      accent: const Color(0xFF2E7D32),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _InsightTile(
                      icon: Icons.headphones_rounded,
                      label: AppTexts.inProgress,
                      value: '$inProgressCount',
                      accent: Colors.blueAccent,
                    ),
                  ),
                ],
              ),
              if (inProgressCount > 0 && onContinueListening != null) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onContinueListening,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary2,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: Text(
                      AppTexts.continueListening,
                      style: const TextStyle(fontWeight: FontWeight.w700),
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

  const _InsightTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: HomePageTheme.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Column(
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: HomePageTheme.inkPrimary.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }
}
