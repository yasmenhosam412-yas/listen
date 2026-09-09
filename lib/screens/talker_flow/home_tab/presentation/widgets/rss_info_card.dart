import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class RssInfoCard extends StatelessWidget {
  const RssInfoCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
        border: Border.all(color: HomePageTheme.hairline),
        boxShadow: HomePageTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: HomePageTheme.surfaceMuted,
                  borderRadius: BorderRadius.circular(HomePageTheme.radiusSm),
                ),
                child: Icon(
                  Icons.rss_feed_rounded,
                  color: HomePageTheme.inkPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                AppTexts.whatIsRss,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            AppTexts.rssInfoBody,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: HomePageTheme.inkMuted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppTexts.rssInfoBullets,
            style: TextStyle(
              fontSize: 12,
              height: 1.6,
              color: HomePageTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
