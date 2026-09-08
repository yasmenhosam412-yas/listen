import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/listening_streak_store.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class PremiumBadgesCard extends StatelessWidget {
  const PremiumBadgesCard({super.key, required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final premium = context.watch<PremiumCubit>().state.isPremium;
    final badges = <(IconData, String, bool)>[
      (Icons.workspace_premium_rounded, AppTexts.premiumBadge, premium),
      (Icons.local_fire_department_rounded, AppTexts.premiumBadgeStreak30, streak >= 30),
      (Icons.menu_book_rounded, AppTexts.premiumBadgeHifz, premium),
      (Icons.emoji_events_rounded, AppTexts.premiumBadgeTop, premium && streak >= 7),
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
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final badge in badges)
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
  const PremiumBadgesFromStreak({super.key});

  @override
  State<PremiumBadgesFromStreak> createState() => _PremiumBadgesFromStreakState();
}

class _PremiumBadgesFromStreakState extends State<PremiumBadgesFromStreak> {
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    ListeningStreakStore().getInfo().then((info) {
      if (mounted) setState(() => _streak = info.currentStreak);
    });
  }

  @override
  Widget build(BuildContext context) => PremiumBadgesCard(streak: _streak);
}
