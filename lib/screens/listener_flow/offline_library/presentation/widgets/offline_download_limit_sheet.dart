import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

Future<void> showOfflineDownloadLimitSheet(
  BuildContext context, {
  required int used,
}) {
  final max = MonetizationConfig.freeOfflineDownloadLimit;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: HomePageTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: HomePageTheme.hairline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Icon(
                Icons.lock_rounded,
                size: 36,
                color: AppColors.amberTwo,
              ),
              const SizedBox(height: 12),
              Text(
                AppTexts.premiumDownloadLimitTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppTexts.premiumDownloadLimitBody(max),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: HomePageTheme.inkMuted,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                AppTexts.offlineFreeQuota(used.clamp(0, max), max),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.amberTwo,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  context.push(Routes.premium);
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: AppColors.amberTwo,
                  foregroundColor: Colors.black87,
                ),
                child: Text(AppTexts.premiumDownloadUnlockCta),
              ),
            ],
          ),
        ),
      );
    },
  );
}
