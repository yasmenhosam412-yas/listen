import 'package:flutter/material.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';

class RssInfoCard extends StatelessWidget {
  const RssInfoCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary2.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary2.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.rss_feed_rounded,
                color: AppColors.primary2,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                "What is RSS?",
                style: AppTextStyles.font16Black.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            "RSS (Really Simple Syndication) allows you to sync your entire podcast from other platforms (like Spotify for Podcasters, RSS.com, etc.) automatically.",
            style: AppTextStyles.font14Black.copyWith(
              fontSize: 13,
              height: 1.5,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "• Automatically imports all episodes.\n"
            "• Fetches title, description, and cover photo from your feed.\n"
            "• Keeps your channel updated whenever you publish elsewhere.",
            style: AppTextStyles.font14Black.copyWith(
              fontSize: 12,
              height: 1.6,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}
