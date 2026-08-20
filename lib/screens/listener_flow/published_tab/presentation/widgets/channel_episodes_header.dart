import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';

class ChannelEpisodesHeader extends StatelessWidget {
  const ChannelEpisodesHeader({super.key, required this.episodeCount});

  final int episodeCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Expanded(child: HomeSectionHeader(title: AppTexts.episodes)),
          Text(
            AppTexts.episodesCount(episodeCount),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: HomePageTheme.inkPrimary.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}
