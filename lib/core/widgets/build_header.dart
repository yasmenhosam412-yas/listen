import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../utils/app_text_styles.dart';

class BuildHeader extends StatelessWidget {
  final String title;
  final String waves;
  /// Smaller illustration + title — e.g. auth wizards with less top whitespace.
  final bool compact;

  const BuildHeader({
    super.key,
    required this.title,
    required this.waves,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);
    final lottieHeight = compact ? size.height * 0.14 : size.height * 0.3;
    final lottieWidth = compact ? size.width * 0.42 : size.width * 0.5;
    final titleSize = compact ? 16.0 : 18.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Center(
          child: Lottie.asset(
            waves,
            width: lottieWidth,
            height: lottieHeight,
          ),
        ),
        Positioned(
          bottom: compact ? -2 : -5,
          right: 5,
          left: 5,
          child: Text(
            title,
            style: (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black)
                .copyWith(fontSize: titleSize),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
