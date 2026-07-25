import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/section_header.dart';

/// Daily + weekly listening goals to nudge habit formation.
class DailyListeningGoalCard extends StatelessWidget {
  const DailyListeningGoalCard({
    super.key,
    required this.completedEpisodes,
    required this.inProgressCount,
    this.onContinue,
  });

  final List<UserProgressModel>? completedEpisodes;
  final int inProgressCount;
  final VoidCallback? onContinue;

  static const int dailyTarget = 1;
  static const int weeklyTarget = 5;

  int get _completedToday {
    final list = completedEpisodes;
    if (list == null || list.isEmpty) return 0;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    return list.where((e) {
      final at = e.updatedAt;
      if (at == null) return false;
      return !at.isBefore(start);
    }).length;
  }

  int get _completedThisWeek {
    final list = completedEpisodes;
    if (list == null || list.isEmpty) return 0;
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final start = DateTime(weekStart.year, weekStart.month, weekStart.day);
    return list.where((e) {
      final at = e.updatedAt;
      if (at == null) return false;
      return !at.isBefore(start);
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final today = _completedToday.clamp(0, dailyTarget);
    final week = _completedThisWeek.clamp(0, weeklyTarget);
    final dailyDone = _completedToday >= dailyTarget;
    final weeklyDone = _completedThisWeek >= weeklyTarget;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: AppTexts.dailyGoal),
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
              _GoalRow(
                icon: Icons.today_rounded,
                title: AppTexts.profileDailyGoalTitle,
                subtitle: dailyDone
                    ? AppTexts.profileDailyGoalDone
                    : AppTexts.profileDailyGoalProgress(
                        '$_completedToday',
                        '$dailyTarget',
                      ),
                progress: (today / dailyTarget).clamp(0.0, 1.0),
                accent: dailyDone
                    ? const Color(0xFF2E7D32)
                    : AppColors.primary2,
                done: dailyDone,
              ),
              const SizedBox(height: 14),
              Divider(height: 1, color: HomePageTheme.hairline),
              const SizedBox(height: 14),
              _GoalRow(
                icon: Icons.date_range_rounded,
                title: AppTexts.profileWeeklyGoalTitle,
                subtitle: weeklyDone
                    ? AppTexts.profileWeeklyGoalDone
                    : AppTexts.profileWeeklyGoalProgress(
                        '$_completedThisWeek',
                        '$weeklyTarget',
                      ),
                progress: (week / weeklyTarget).clamp(0.0, 1.0),
                accent: weeklyDone ? AppColors.amberTwo : AppColors.primary,
                done: weeklyDone,
              ),
              if (!dailyDone && inProgressCount > 0 && onContinue != null) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onContinue,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary2,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: Text(
                      AppTexts.profileFinishAnEpisode,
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

class _GoalRow extends StatelessWidget {
  const _GoalRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.accent,
    required this.done,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final double progress;
  final Color accent;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            done ? Icons.check_circle_rounded : icon,
            color: accent,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: HomePageTheme.inkMuted,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: accent.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation(accent),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
