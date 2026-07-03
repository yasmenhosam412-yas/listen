import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class FavHeader extends StatelessWidget {
  const FavHeader({
    super.key,
    required this.itemCount,
    required this.quranOnly,
  });

  final int itemCount;
  final bool quranOnly;

  @override
  Widget build(BuildContext context) {
    final subtitle = quranOnly
        ? AppTexts.favoritesFilteredQuran
        : itemCount == 0
        ? AppTexts.favoritesAll
        : '${AppTexts.favoritesAll} · $itemCount';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppTexts.favourites,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: HomePageTheme.inkPrimary,
                    letterSpacing: -0.6,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: HomePageTheme.inkPrimary.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: HomePageTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: HomePageTheme.hairline),
              boxShadow: HomePageTheme.cardShadow,
            ),
            child: const Icon(
              Icons.favorite_rounded,
              color: Color(0xFFE53935),
              size: 22,
            ),
          ),
        ],
      ),
    );
  }
}
