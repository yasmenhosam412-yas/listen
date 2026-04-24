import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../utils/app_text_styles.dart';

class BuildHeader extends StatelessWidget {
  final String title;
  final String waves;
  const BuildHeader({super.key, required this.title, required this.waves});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      children: [
        Center(
          child: Lottie.asset(
            waves,
            width: MediaQuery.sizeOf(context).width * 0.5,
            height: MediaQuery.sizeOf(context).height * 0.3,
          ),
        ),
        Positioned(
          bottom: -5,
          right: 5,
          left: 5,
          child: Text(
            title,
            style: (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black).copyWith(fontSize: 18),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
