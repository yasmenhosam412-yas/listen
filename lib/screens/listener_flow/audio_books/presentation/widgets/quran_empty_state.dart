import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class QuranEmptyState extends StatelessWidget {
  const QuranEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: 0.18),
                    AppColors.primary2.withValues(alpha: 0.12),
                  ],
                ),
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 34,
                color: AppColors.primary2.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              AppTexts.noSurahFound,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppTexts.searchSurahHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: HomePageTheme.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
