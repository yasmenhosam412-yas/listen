import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/playback_speed_cubit.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';

import 'player_theme.dart';

class PlayerSpeedPresets extends StatelessWidget {
  const PlayerSpeedPresets({super.key});

  static String _label(double speed) {
    if (speed == speed.roundToDouble()) {
      return '${speed.toInt()}x';
    }
    return '${speed}x';
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlaybackSpeedCubit, PlaybackSpeedState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppTexts.playbackSpeed,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: PlayerTheme.inkMuted,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: PlaybackSpeedCubit.presets.map((speed) {
                final isSelected = state.speed == speed;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: speed != PlaybackSpeedCubit.presets.last ? 8 : 0,
                    ),
                    child: _SpeedChip(
                      label: _label(speed),
                      isSelected: isSelected,
                      onTap: () =>
                          context.read<PlaybackSpeedCubit>().setSpeed(speed),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }
}

class _SpeedChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SpeedChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected
          ? AppColors.primary2.withValues(alpha: 0.14)
          : PlayerTheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppColors.primary2 : PlayerTheme.hairline,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              color: isSelected ? AppColors.primary2 : PlayerTheme.ink,
            ),
          ),
        ),
      ),
    );
  }
}
