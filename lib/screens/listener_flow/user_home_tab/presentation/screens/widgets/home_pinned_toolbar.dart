import 'package:flutter/material.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_compact_toolbar.dart';

class HomePinnedToolbarDelegate extends SliverPersistentHeaderDelegate {
  HomePinnedToolbarDelegate({
    required this.isEnglish,
    required this.isDark,
    required this.onToggleLanguage,
    required this.onSelectNew,
  });

  final bool isEnglish;
  final bool isDark;
  final VoidCallback onToggleLanguage;
  final void Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;

  static const double height = HomeCompactToolbar.height;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return HomeCompactToolbar(
      isEnglish: isEnglish,
      onToggleLanguage: onToggleLanguage,
      onSelectNew: onSelectNew,
    );
  }

  @override
  bool shouldRebuild(covariant HomePinnedToolbarDelegate oldDelegate) {
    return oldDelegate.isEnglish != isEnglish || oldDelegate.isDark != isDark;
  }
}
