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
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: filtered
                      ? [
                          AppColors.primary.withValues(alpha: 0.18),
                          AppColors.primary2.withValues(alpha: 0.12),
                        ]
                      : [
                          const Color(0xFFE53935).withValues(alpha: 0.18),
                          const Color(0xFFC62828).withValues(alpha: 0.12),
                        ],
                ),
              ),
              child: Icon(
                filtered
                    ? Icons.search_off_rounded
                    : Icons.favorite_border_rounded,
                size: 34,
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
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            if (filtered) ...[
              const SizedBox(height: 8),
              Text(
                AppTexts.tryAdjustingSearch,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: HomePageTheme.inkMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
