import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class PublishedTabHeader extends StatelessWidget {
  const PublishedTabHeader({
    super.key,
    required this.onSearchChanged,
  });

  final ValueChanged<String> onSearchChanged;

  static const double height = 118;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: HomePageTheme.canvas,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTexts.discover.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
              color: HomePageTheme.inkMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppTexts.discover,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: TextField(
              onChanged: onSearchChanged,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: HomePageTheme.inkPrimary,
              ),
              decoration: InputDecoration(
                hintText: AppTexts.searchPodcasts,
                hintStyle: TextStyle(
                  color: HomePageTheme.inkPrimary.withValues(alpha: 0.45),
                  fontSize: 14,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: HomePageTheme.inkPrimary.withValues(alpha: 0.5),
                  size: 22,
                ),
                filled: true,
                fillColor: HomePageTheme.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: HomePageTheme.hairline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: HomePageTheme.inkPrimary,
                    width: 1.2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PublishedHeaderDelegate extends SliverPersistentHeaderDelegate {
  PublishedHeaderDelegate({
    required this.onSearchChanged,
    this.isDark = false,
  });

  final ValueChanged<String> onSearchChanged;
  final bool isDark;

  @override
  double get minExtent => PublishedTabHeader.height;

  @override
  double get maxExtent => PublishedTabHeader.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return PublishedTabHeader(onSearchChanged: onSearchChanged);
  }

  @override
  bool shouldRebuild(covariant PublishedHeaderDelegate oldDelegate) =>
      oldDelegate.isDark != isDark;
}
