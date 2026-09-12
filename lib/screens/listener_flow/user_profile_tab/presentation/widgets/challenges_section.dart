import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/section_header.dart';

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
  final int weekCompleted;
  final int currentStreak;

  const ChallengesSection({
    super.key,
    required this.completedEpisodes,
    this.weekCompleted = 0,
    this.currentStreak = 0,
  });

  @override
  Widget build(BuildContext context) {
    final challenges = [
      ChallengeModel(
        title: AppTexts.challengeEarlyBird,
        description: AppTexts.challengeEarlyBirdDesc,
        icon: Icons.wb_sunny_rounded,
        progress: (completedEpisodes / 5).clamp(0.0, 1.0),
        goal: '$completedEpisodes/5',
        color: Colors.orange,
      ),
      ChallengeModel(
        title: AppTexts.challengeEnthusiast,
        description: AppTexts.challengeEnthusiastDesc,
        icon: Icons.auto_awesome_rounded,
        progress: (completedEpisodes / 20).clamp(0.0, 1.0),
        goal: '$completedEpisodes/20',
        color: AppColors.primary,
      ),
      ChallengeModel(
        title: AppTexts.challengeKnowledgeSeeker,
        description: AppTexts.challengeKnowledgeSeekerDesc,
        icon: Icons.psychology_rounded,
        progress: (completedEpisodes / 50).clamp(0.0, 1.0),
        goal: '$completedEpisodes/50',
        color: Colors.purple,
      ),
      ChallengeModel(
        title: AppTexts.challengeWeeklyWarrior,
        description: AppTexts.challengeWeeklyWarriorDesc,
        icon: Icons.calendar_month_rounded,
        progress: (weekCompleted / 5).clamp(0.0, 1.0),
        goal: '$weekCompleted/5',
        color: AppColors.amberTwo,
      ),
      ChallengeModel(
        title: AppTexts.challengeStreakStarter,
        description: AppTexts.challengeStreakStarterDesc,
        icon: Icons.local_fire_department_rounded,
        progress: (currentStreak / 7).clamp(0.0, 1.0),
        goal: '$currentStreak/7',
        color: Colors.deepOrange,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: AppTexts.activeChallenges),
        const SizedBox(height: 12),
        SizedBox(
          height: 156,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: challenges.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final challenge = challenges[index];
              final done = challenge.progress >= 1.0;
              return Container(
                width: 210,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: HomePageTheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: done
                        ? challenge.color.withValues(alpha: 0.45)
                        : HomePageTheme.hairline,
                  ),
                  boxShadow: HomePageTheme.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: challenge.color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            challenge.icon,
                            color: challenge.color,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            challenge.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: HomePageTheme.inkPrimary,
                            ),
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
                      style: TextStyle(
                        color: HomePageTheme.inkMuted,
                        fontSize: 11,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Text(
                      done
                          ? AppTexts.coachChallengeRewardHint
                          : challenge.goal,
                      style: TextStyle(
                        color: challenge.color,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: challenge.progress,
                        backgroundColor:
                            challenge.color.withValues(alpha: 0.12),
                        valueColor:
                            AlwaysStoppedAnimation<Color>(challenge.color),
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
