import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class PublishedEmptyState extends StatelessWidget {
  const PublishedEmptyState({super.key, this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.symmetric(
          horizontal: AppPadding.large,
          vertical: AppPadding.xlarge,
        ),
        constraints: const BoxConstraints(maxWidth: 400),
        decoration: BoxDecoration(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: HomePageTheme.hairline),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.podcasts_outlined,
              size: 48,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              AppTexts.noResultsFound,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppTexts.tryAdjustingSearch,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: HomePageTheme.inkPrimary.withValues(alpha: 0.6),
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: CustomElevatedButton(
                  text: AppTexts.reload,
                  onPressed: onRetry,
                  backgroundColor: AppColors.primary2,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
