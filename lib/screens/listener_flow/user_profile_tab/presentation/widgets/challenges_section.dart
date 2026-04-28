import 'package:flutter/material.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';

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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Active Challenges",
                style: AppTextStyles.font16Black.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                "View All",
                style: TextStyle(color: AppColors.primary2, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: challenges.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final challenge = challenges[index];
              return Container(
                width: 200,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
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
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      challenge.description,
                      style: const TextStyle(color: Colors.black54, fontSize: 11),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          challenge.goal,
                          style: TextStyle(
                            color: challenge.color,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        if (challenge.progress >= 1.0)
                          const Icon(Icons.check_circle, color: Colors.green, size: 16),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: challenge.progress,
                        backgroundColor: challenge.color.withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation<Color>(challenge.color),
                        minHeight: 4,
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
