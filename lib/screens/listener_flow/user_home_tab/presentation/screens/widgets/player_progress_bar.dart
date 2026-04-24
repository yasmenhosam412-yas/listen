import 'package:flutter/material.dart';

import '../../../../../../core/utils/app_colors.dart';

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
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    if (duration.inHours > 0) {
      return "${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
    }
    return "$twoDigitMinutes:$twoDigitSeconds";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 8,
            thumbShape: const RoundSliderThumbShape(
              enabledThumbRadius: 10,
              elevation: 5,
            ),
            overlayShape: const RoundSliderOverlayShape(
              overlayRadius: 24,
            ),
            activeTrackColor: AppColors.primary2,
            inactiveTrackColor: AppColors.primary2.withValues(alpha: isDark ? 0.2 : 0.1),
            thumbColor: Colors.white,
            trackShape: const RoundedRectSliderTrackShape(),
          ),
          child: Slider(
            min: 0,
            max: 1,
            value: sliderValue.clamp(0, 1),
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
                _formatDuration(position),
                style: TextStyle(
                  color: isDark ? Colors.white70 : Colors.black45,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                _formatDuration(total),
                style: TextStyle(
                  color: isDark ? Colors.white70 : Colors.black45,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
