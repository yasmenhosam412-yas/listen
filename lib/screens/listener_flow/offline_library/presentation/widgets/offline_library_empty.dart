import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class OfflineLibraryEmpty extends StatelessWidget {
  const OfflineLibraryEmpty({super.key, this.filtered = false});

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
                  colors: [
                    AppColors.primary.withValues(alpha: 0.18),
                    AppColors.primary2.withValues(alpha: 0.12),
                  ],
                ),
              ),
              child: Icon(
                filtered
                    ? Icons.search_off_rounded
                    : Icons.cloud_download_outlined,
                size: 34,
                color: AppColors.primary2,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              filtered ? AppTexts.noResultsFound : AppTexts.downloadedEmpty,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              filtered
                  ? AppTexts.tryAdjustingSearch
                  : AppTexts.downloadedEmptyHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: HomePageTheme.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
