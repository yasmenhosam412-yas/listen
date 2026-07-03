import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'player_theme.dart';

class PlayerInfo extends StatelessWidget {
  final String title;
  final String source;

  const PlayerInfo({
    super.key,
    required this.title,
    required this.source,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.primary2.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary2.withValues(alpha: 0.2)),
          ),
          child: Text(
            source.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.primary2,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: PlayerTheme.ink,
            letterSpacing: -0.6,
            height: 1.25,
          ),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8),
        Text(
          AppTexts.podcast,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: PlayerTheme.inkMuted.withValues(alpha: 0.9),
          ),
        ),
      ],
    );
  }
}
