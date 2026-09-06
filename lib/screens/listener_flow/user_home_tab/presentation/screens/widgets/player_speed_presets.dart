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
                fontWeight: FontWeight.w600,
                color: PlayerTheme.inkMuted,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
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
    return Material(
      color: isSelected
          ? AppColors.primary2.withValues(alpha: 0.14)
          : PlayerTheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: locked
                  ? AppColors.amber.withValues(alpha: 0.55)
                  : isSelected
                      ? AppColors.primary2
                      : PlayerTheme.hairline,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (locked) ...[
                Icon(
                  Icons.lock_rounded,
                  size: 13,
                  color: AppColors.amberTwo,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: locked
                      ? AppColors.amberTwo
                      : isSelected
                          ? AppColors.primary2
                          : PlayerTheme.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
