import 'package:flutter/material.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';
import '../controllers/profile_state.dart';

class LevelBadge extends StatelessWidget {
  final ProfileState state;

  const LevelBadge({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final completedCount = state.userCompltedModel?.length ?? 0;

    String levelTitle;
    Color levelColor;
    IconData levelIcon;
    int levelNumber;
    int levelStart;
    int nextLevelThreshold;
    String rank;
    List<Color> gradientColors;

    if (completedCount < 50) {
      levelNumber = (completedCount ~/ 5) + 1;
      levelStart = (levelNumber - 1) * 5;
      nextLevelThreshold = levelNumber * 5;
    } else {
      levelNumber = 10 + ((completedCount - 50) ~/ 10) + 1;
      levelStart = 50 + (levelNumber - 11) * 10;
      nextLevelThreshold = levelStart + 10;
    }

    if (completedCount >= 50) {
      levelTitle = AppTexts.levelPodcastLegend;
      levelColor = AppColors.redBlood;
      levelIcon = Icons.workspace_premium_rounded;
      rank = "Diamond";
      gradientColors = [const Color(0xFF450606), AppColors.redBlood];
    } else if (completedCount >= 25) {
      levelTitle = AppTexts.levelPodcastGuru;
      levelColor = AppColors.amber;
      levelIcon = Icons.military_tech_rounded;
      rank = "Platinum";
      gradientColors = [const Color(0xFF9E6E00), AppColors.amber];
    } else if (completedCount >= 10) {
      levelTitle = AppTexts.levelActiveExplorer;
      levelColor = AppColors.primary;
      levelIcon = Icons.explore_rounded;
      rank = "Gold";
      gradientColors = [const Color(0xFF0D47A1), AppColors.primary];
    } else if (completedCount >= 3) {
      levelTitle = AppTexts.levelSteadyListener;
      levelColor = Colors.blue;
      levelIcon = Icons.headset_rounded;
      rank = "Silver";
      gradientColors = [const Color(0xFF1565C0), Colors.blue];
    } else {
      levelTitle = AppTexts.levelNoviceListener;
      levelColor = Colors.grey;
      levelIcon = Icons.shield_outlined;
      rank = "Bronze";
      gradientColors = [const Color(0xFF424242), Colors.grey];
    }

    double progress = ((completedCount - levelStart) / (nextLevelThreshold - levelStart)).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: levelColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              top: -20,
              child: CircleAvatar(
                radius: 60,
                backgroundColor: Colors.white.withValues(alpha: 0.1),
              ),
            ),
            Positioned(
              left: -10,
              bottom: -30,
              child: CircleAvatar(
                radius: 40,
                backgroundColor: Colors.white.withValues(alpha: 0.05),
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              "${rank.toUpperCase()} • LVL $levelNumber",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            levelTitle,
                            style: AppTextStyles.font16White.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(levelIcon, color: Colors.white, size: 32),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppTexts.levelEpisodesProgress(
                          '$completedCount',
                          '$nextLevelThreshold',
                        ),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        "${(progress * 100).toInt()}%",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Stack(
                    children: [
                      Container(
                        height: 8,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: progress,
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withValues(alpha: 0.5),
                                blurRadius: 4,
                                offset: const Offset(0, 0),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
