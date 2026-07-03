import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'player_theme.dart';

class PlayerProgressBar extends StatelessWidget {
  final double sliderValue;
  final Duration position;
  final Duration total;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final VoidCallback onChangeStart;

  const PlayerProgressBar({
    super.key,
    required this.sliderValue,
    required this.position,
    required this.total,
    required this.onChanged,
    required this.onChangeEnd,
    required this.onChangeStart,
  });

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    if (duration.inHours > 0) {
      return "${twoDigits(duration.inHours)}:$minutes:$seconds";
    }
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    final progress = sliderValue.clamp(0.0, 1.0);

    return Column(
      children: [
        Container(
          height: 6,
          decoration: BoxDecoration(
            color: AppColors.primary2.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: constraints.maxWidth * progress,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      gradient: PlayerTheme.playGradient,
                    ),
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 6,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7,
                        elevation: 2,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 16,
                      ),
                      activeTrackColor: Colors.transparent,
                      inactiveTrackColor: Colors.transparent,
                      thumbColor: Colors.white,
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
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _timeChip(_formatDuration(position), isElapsed: true),
              _timeChip(_formatDuration(total)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _timeChip(String text, {bool isElapsed = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isElapsed
            ? AppColors.primary2.withValues(alpha: 0.1)
            : PlayerTheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isElapsed
              ? AppColors.primary2.withValues(alpha: 0.2)
              : PlayerTheme.hairline,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isElapsed ? AppColors.primary2 : PlayerTheme.inkMuted,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
