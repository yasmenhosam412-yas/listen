import 'package:flutter/material.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

class AnalyticsPlusCard extends StatelessWidget {
  const AnalyticsPlusCard({super.key, required this.episodes});

  final List<PodcastEpisodePublishModel> episodes;

  @override
  Widget build(BuildContext context) {
    final premium = PremiumAccess.unlocksNonCore(context);
    final listeners = episodes.fold<int>(0, (s, e) => s + e.stats.listenersCount);
    final likes = episodes.fold<int>(0, (s, e) => s + e.stats.likesCount);
    final comments = episodes.fold<int>(0, (s, e) => s + e.stats.commentsCount);
    final rate = listeners == 0 ? 0.0 : (likes / listeners) * 100;
    final top = [...episodes]
      ..sort((a, b) => b.stats.listenersCount.compareTo(a.stats.listenersCount));
    final drop = [...episodes]
      ..sort((a, b) => a.stats.listenersCount.compareTo(b.stats.listenersCount));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                AppTexts.premiumAnalyticsPlus,
                style: TextStyle(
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
          if (!premium)
            Text(
              AppTexts.premiumAnalyticsLocked,
              style: TextStyle(color: HomePageTheme.inkMuted, fontSize: 13),
            )
          else ...[
            Text(AppTexts.premiumAnalyticsRetention('${rate.toStringAsFixed(1)}%')),
            const SizedBox(height: 6),
            Text('${AppTexts.premiumAnalyticsComments}: $comments'),
            if (top.isNotEmpty)
              Text(
                '${AppTexts.premiumAnalyticsTop}: ${top.first.title}',
              ),
            if (drop.isNotEmpty)
              Text(
                '${AppTexts.premiumAnalyticsDrop}: ${drop.first.title}',
              ),
          ],
        ],
      ),
    );
  }
}
