import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/global/playback_speed_cubit.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/routes/routes.dart';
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
        final isPremium = context.watch<PremiumCubit>().state.isPremium;
        if (!isPremium && PlaybackSpeedCubit.isPremiumOnly(state.speed)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            context.read<PlaybackSpeedCubit>().setSpeed(1.0);
          });
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppTexts.playbackSpeed,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: PlayerTheme.inkMuted,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: PlayerTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: PlayerTheme.hairline),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final speed in PlaybackSpeedCubit.freePresets)
                      _SpeedChip(
                        label: _label(speed),
                        isSelected: state.speed == speed,
                        locked: false,
                        onTap: () =>
                            context.read<PlaybackSpeedCubit>().setSpeed(speed),
                      ),
                    for (final speed in PlaybackSpeedCubit.premiumPresets)
                      _SpeedChip(
                        label: _label(speed),
                        isSelected: state.speed == speed,
                        locked: !isPremium,
                        onTap: () {
                          if (!isPremium) {
                            context.push(Routes.premium);
                            return;
                          }
                          context.read<PlaybackSpeedCubit>().setSpeed(speed);
                        },
                      ),
                  ],
                ),
              ),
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
  final bool locked;
  final VoidCallback onTap;

  const _SpeedChip({
    required this.label,
    required this.isSelected,
    required this.locked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: isSelected ? AppColors.amberTwo : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (locked) ...[
                  Icon(
                    Icons.lock_rounded,
                    size: 12,
                    color: isSelected ? Colors.white : AppColors.amberTwo,
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isSelected
                        ? Colors.white
                        : locked
                            ? AppColors.amberTwo
                            : PlayerTheme.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
