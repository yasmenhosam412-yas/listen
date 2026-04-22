import 'package:flutter/material.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../controllers/profile_state.dart';

class LevelBadge extends StatelessWidget {
  final ProfileState state;

  const LevelBadge({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final completedCount = state.userCompltedModel?.length ?? 0;
    String level = "Novice Listener";
    Color levelColor = Colors.grey;
    IconData levelIcon = Icons.shield_outlined;

    if (completedCount > 20) {
      level = "Podcast Guru";
      levelColor = AppColors.amber;
      levelIcon = Icons.workspace_premium_rounded;
    } else if (completedCount > 5) {
      level = "Active Explorer";
      levelColor = AppColors.primary;
      levelIcon = Icons.explore_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: levelColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: levelColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: levelColor.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(levelIcon, color: levelColor, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  level,
                  style: AppTextStyles.font16Black.copyWith(
                    fontWeight: FontWeight.bold,
                    color: levelColor,
                  ),
                ),
                Text(
                  "$completedCount episodes completed",
                  style: AppTextStyles.font14Black.copyWith(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: levelColor),
        ],
      ),
    );
  }
}
