import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';

/// Motivational next-milestone nudge based on completed episode count.
class ListeningMotivationCard extends StatelessWidget {
  const ListeningMotivationCard({
    super.key,
    required this.completedCount,
    required this.planCount,
    required this.inProgressCount,
    this.onContinue,
    this.onOpenPlan,
  });

  final int completedCount;
  final int planCount;
  final int inProgressCount;
  final VoidCallback? onContinue;
  final VoidCallback? onOpenPlan;

  ({int next, String label}) get _milestone {
    const milestones = [3, 5, 10, 20, 25, 50, 100];
    for (final m in milestones) {
      if (completedCount < m) {
        return (next: m, label: AppTexts.profileMilestoneEpisodes('$m'));
      }
    }
    return (
      next: ((completedCount ~/ 50) + 1) * 50,
      label: AppTexts.profileMilestoneEpisodes(
        '${((completedCount ~/ 50) + 1) * 50}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final milestone = _milestone;
    final remaining = (milestone.next - completedCount).clamp(0, milestone.next);
    final progress =
        (completedCount / milestone.next).clamp(0.0, 1.0).toDouble();

    String tip;
    VoidCallback? action;
    String actionLabel;

    if (inProgressCount > 0 && onContinue != null) {
      tip = AppTexts.profileMotivationContinue;
      action = onContinue;
      actionLabel = AppTexts.continueListening;
    } else if (planCount > 0 && onOpenPlan != null) {
      tip = AppTexts.profileMotivationPlan;
      action = onOpenPlan;
      actionLabel = AppTexts.listeningPlan;
    } else {
      tip = AppTexts.profileMotivationDiscover;
      action = null;
      actionLabel = '';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primary2],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppTexts.profileNextMilestone,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      milestone.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                AppTexts.profileEpisodesLeft('$remaining'),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              valueColor: const AlwaysStoppedAnimation(Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            tip,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 13,
              height: 1.35,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: action,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primary2,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
