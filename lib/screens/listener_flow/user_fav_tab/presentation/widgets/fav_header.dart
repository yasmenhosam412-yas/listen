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
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        decoration: BoxDecoration(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: HomePageTheme.hairline),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: HomePageTheme.surfaceMuted,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.favorite_rounded,
                color: HomePageTheme.inkPrimary,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppTexts.favourites,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: HomePageTheme.inkPrimary,
                      letterSpacing: -0.5,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: HomePageTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
