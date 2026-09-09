import 'package:flutter/material.dart';

/// AdMob banner is not shipped while the app is fully free.
class BannerAdWidget extends StatelessWidget {
  const BannerAdWidget({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

typedef HomeBannerAd = BannerAdWidget;
