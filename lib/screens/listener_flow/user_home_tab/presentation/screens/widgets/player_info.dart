import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'player_theme.dart';

class PlayerInfo extends StatelessWidget {
  final String title;
  final String source;
  final String? subtitle;

  const PlayerInfo({
    super.key,
    required this.title,
    required this.source,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final showSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.amber.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              source.toUpperCase(),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: AppColors.amberTwo,
                letterSpacing: 1.1,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          textAlign: TextAlign.start,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: PlayerTheme.ink,
            letterSpacing: -0.5,
            height: 1.2,
          ),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        if (showSubtitle) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!.trim(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: PlayerTheme.inkMuted,
            ),
          ),
        ],
      ],
    );
  }
}
