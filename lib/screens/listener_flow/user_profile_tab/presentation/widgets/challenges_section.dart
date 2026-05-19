import 'package:flutter/material.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';
import 'section_header.dart';

class ChallengeModel {
  final String title;
  final String description;
  final IconData icon;
  final double progress;
  final String goal;
  final Color color;

  ChallengeModel({
    required this.title,
    required this.description,
    required this.icon,
    required this.progress,
    required this.goal,
    required this.color,
  });
}

class ChallengesSection extends StatelessWidget {
  final int completedEpisodes;

  const ChallengesSection({super.key, required this.completedEpisodes});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xff1e1e1e) : Colors.white;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade200;
    final subtitleColor = isDark ? Colors.white54 : Colors.black54;

    final challenges = [
      ChallengeModel(
        title: AppTexts.challengeEarlyBird,
        description: AppTexts.challengeEarlyBirdDesc,
        icon: Icons.wb_sunny_rounded,
        progress: (completedEpisodes / 5).clamp(0.0, 1.0),
        goal: "$completedEpisodes/5",
        color: Colors.orange,
      ),
      ChallengeModel(
        title: AppTexts.challengeEnthusiast,
        description: AppTexts.challengeEnthusiastDesc,
        icon: Icons.auto_awesome_rounded,
        progress: (completedEpisodes / 20).clamp(0.0, 1.0),
        goal: "$completedEpisodes/20",
        color: AppColors.primary,
      ),
      ChallengeModel(
        title: AppTexts.challengeKnowledgeSeeker,
        description: AppTexts.challengeKnowledgeSeekerDesc,
        icon: Icons.psychology_rounded,
        progress: (completedEpisodes / 50).clamp(0.0, 1.0),
        goal: "$completedEpisodes/50",
        color: Colors.purple,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: AppTexts.activeChallenges),
        const SizedBox(height: 16),
        SizedBox(
          height: 148,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: challenges.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final challenge = challenges[index];
              final done = challenge.progress >= 1.0;
              return Container(
                width: 210,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(challenge.icon, color: challenge.color, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            challenge.title,
                            style: (isDark
                                    ? AppTextStyles.font14White
                                    : AppTextStyles.font14Black)
                                .copyWith(fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (done)
                          Icon(
                            Icons.check_circle_rounded,
                            color: Colors.green.shade400,
                            size: 18,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      challenge.description,
                      style: TextStyle(color: subtitleColor, fontSize: 11),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Text(
                      challenge.goal,
                      style: TextStyle(
                        color: challenge.color,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: challenge.progress,
                        backgroundColor: challenge.color.withValues(alpha: 0.15),
                        valueColor: AlwaysStoppedAnimation<Color>(challenge.color),
                        minHeight: 5,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
