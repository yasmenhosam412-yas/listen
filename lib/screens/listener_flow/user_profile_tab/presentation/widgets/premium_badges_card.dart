import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/coach_milestone_rewards.dart';
import 'package:liste/core/global/listening_streak_store.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/listener_level.dart';

class PremiumBadgesCard extends StatelessWidget {
  const PremiumBadgesCard({
    super.key,
    required this.streak,
    this.completedEpisodes = 0,
    this.milestoneBadgeIds = const {},
  });

  final int streak;
  final int completedEpisodes;
  final Set<String> milestoneBadgeIds;

  @override
  Widget build(BuildContext context) {
    final premium = context.watch<PremiumCubit>().state.isPremium;
    final level = ListenerLevelInfo.fromCompleted(completedEpisodes);

    final levelBadges = <(IconData, String, bool, Color)>[
      for (final rank in ListenerLevel.ranks)
        (
          ListenerLevel.iconFor(rank),
          '${ListenerLevel.rankLabelFor(rank)} · ${ListenerLevel.titleFor(rank)}',
          level.hasUnlocked(rank),
          ListenerLevel.colorFor(rank),
        ),
    ];

    final extraBadges = <(IconData, String, bool, Color?)>[
      (Icons.workspace_premium_rounded, AppTexts.premiumBadge, premium, null),
      (
        Icons.local_fire_department_rounded,
        AppTexts.premiumBadgeStreak30,
        streak >= 30,
        null,
      ),
      (Icons.menu_book_rounded, AppTexts.premiumBadgeHifz, premium, null),
      (
        Icons.emoji_events_rounded,
        AppTexts.premiumBadgeTop,
        premium && streak >= 7,
        null,
      ),
      (
        Icons.wb_sunny_rounded,
        AppTexts.coachMilestoneTitle('early_bird'),
        milestoneBadgeIds.contains('early_bird'),
        null,
      ),
      (
        Icons.auto_awesome_rounded,
        AppTexts.coachMilestoneTitle('enthusiast'),
        milestoneBadgeIds.contains('enthusiast'),
        null,
      ),
      (
        Icons.psychology_rounded,
        AppTexts.coachMilestoneTitle('knowledge_seeker'),
        milestoneBadgeIds.contains('knowledge_seeker'),
        null,
      ),
      (
        Icons.calendar_month_rounded,
        AppTexts.coachMilestoneTitle('weekly_warrior'),
        milestoneBadgeIds.contains('weekly_warrior'),
        null,
      ),
      (
        Icons.whatshot_rounded,
        AppTexts.coachMilestoneTitle('streak_starter'),
        milestoneBadgeIds.contains('streak_starter'),
        null,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              AppTexts.premiumBadges,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const Spacer(),
            if (!premium)
              TextButton(
                onPressed: () => PremiumAccess.openPaywall(context),
                child: Text(AppTexts.premiumCta),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          AppTexts.levelBadgesHint(level.rankLabel, level.levelNumber),
          style: TextStyle(fontSize: 12, color: HomePageTheme.inkMuted),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final badge in levelBadges)
              Opacity(
                opacity: badge.$3 ? 1 : 0.42,
                child: Chip(
                  avatar: Icon(badge.$1, size: 16, color: badge.$4),
                  label: Text(badge.$2),
                  backgroundColor: badge.$3
                      ? badge.$4.withValues(alpha: 0.12)
                      : null,
                  side: BorderSide(
                    color: badge.$3
                        ? badge.$4.withValues(alpha: 0.55)
                        : HomePageTheme.hairline,
                  ),
                ),
              ),
            for (final badge in extraBadges)
              Opacity(
                opacity: badge.$3 ? 1 : 0.45,
                child: Chip(
                  avatar: Icon(badge.$1, size: 16),
                  label: Text(badge.$2),
                  side: BorderSide(
                    color: badge.$3
                        ? HomePageTheme.inkPrimary
                        : HomePageTheme.hairline,
                  ),
                ),
              ),
          ],
        ),
        if (!premium)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              AppTexts.premiumBadgesLocked,
              style: TextStyle(fontSize: 12, color: HomePageTheme.inkMuted),
            ),
          ),
      ],
    );
  }
}

class PremiumBadgesFromStreak extends StatefulWidget {
  const PremiumBadgesFromStreak({
    super.key,
    this.completedEpisodes = 0,
  });

  final int completedEpisodes;

  @override
  State<PremiumBadgesFromStreak> createState() =>
      _PremiumBadgesFromStreakState();
}

class _PremiumBadgesFromStreakState extends State<PremiumBadgesFromStreak> {
  int _streak = 0;
  Set<String> _milestones = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final info = await ListeningStreakStore().getInfo();
    final badges = await CoachMilestoneRewards().unlockedBadgeIds();
    if (!mounted) return;
    setState(() {
      _streak = info.currentStreak;
      _milestones = badges;
    });
  }

  @override
  Widget build(BuildContext context) => PremiumBadgesCard(
        streak: _streak,
        completedEpisodes: widget.completedEpisodes,
        milestoneBadgeIds: _milestones,
      );
}
