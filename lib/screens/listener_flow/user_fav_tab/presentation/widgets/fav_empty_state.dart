import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class FavEmptyState extends StatelessWidget {
  const FavEmptyState({super.key, this.filtered = false});

  final bool filtered;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: filtered
                      ? [
                          AppColors.primary.withValues(alpha: 0.18),
                          AppColors.primary2.withValues(alpha: 0.12),
                        ]
                      : [
                          const Color(0xFFE53935).withValues(alpha: 0.16),
                          const Color(0xFFFFCC80).withValues(alpha: 0.22),
                        ],
                ),
              ),
              child: Icon(
                filtered
                    ? Icons.search_off_rounded
                    : Icons.library_music_rounded,
                size: 38,
                color: filtered
                    ? AppColors.primary2
                    : const Color(0xFFE53935),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              filtered ? AppTexts.noResultsFound : AppTexts.noFavYet,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              filtered ? AppTexts.tryAdjustingSearch : AppTexts.noFavYetDetail,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: HomePageTheme.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
