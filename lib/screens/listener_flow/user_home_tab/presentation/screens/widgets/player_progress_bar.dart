import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'player_theme.dart';

class PlayerProgressBar extends StatelessWidget {
  final double sliderValue;
  final Duration position;
  final Duration total;
  final bool seeking;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final VoidCallback onChangeStart;

  const PlayerProgressBar({
    super.key,
    required this.sliderValue,
    required this.position,
    required this.total,
    this.seeking = false,
    required this.onChanged,
    required this.onChangeEnd,
    required this.onChangeStart,
  });

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    if (duration.inHours > 0) {
      return '${twoDigits(duration.inHours)}:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final progress = sliderValue.clamp(0.0, 1.0);
    final shown = seeking && total.inMilliseconds > 0
        ? Duration(
            milliseconds: (progress * total.inMilliseconds).round(),
          )
        : position;

    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(
              enabledThumbRadius: 6,
              elevation: 0,
            ),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            activeTrackColor: AppColors.amberTwo,
            inactiveTrackColor: PlayerTheme.ink.withValues(alpha: 0.12),
            thumbColor: PlayerTheme.ink,
            overlayColor: AppColors.amber.withValues(alpha: 0.18),
          ),
          child: Slider(
            min: 0,
            max: 1,
            value: progress,
            onChangeStart: (_) => onChangeStart(),
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDuration(shown),
                style: TextStyle(
                  color: seeking ? AppColors.amberTwo : PlayerTheme.inkMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                _formatDuration(total),
                style: TextStyle(
                  color: PlayerTheme.inkMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
