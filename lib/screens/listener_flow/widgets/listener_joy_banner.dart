import 'package:flutter/material.dart';
import 'package:liste/core/widgets/joy_app_banner.dart';

/// Joy app promo strip used across listener flow screens.
class ListenerJoyBanner extends StatelessWidget {
  const ListenerJoyBanner({super.key, this.padding});

  final EdgeInsetsGeometry? padding;

  static const EdgeInsets defaultPadding = EdgeInsets.fromLTRB(16, 8, 16, 8);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? defaultPadding,
      child: const JoyAppBanner(),
    );
  }
}

/// Sliver variant for [CustomScrollView] screens in listener flow.
class ListenerJoyBannerSliver extends StatelessWidget {
  const ListenerJoyBannerSliver({super.key, this.padding});

  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: ListenerJoyBanner(padding: padding),
    );
  }
}
