import 'package:flutter/material.dart';
import 'package:liste/core/moderation/data/moderation_service.dart';
import 'package:liste/core/moderation/presentation/community_guidelines_screen.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

/// Ensures community guidelines are accepted before first publish.
Future<bool> ensureCommunityGuidelinesAccepted(BuildContext context) async {
  final service = sl<ModerationService>();
  if (await service.hasAcceptedCommunityGuidelines()) return true;
  if (!context.mounted) return false;

  final accepted = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: HomePageTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
      ),
      title: Text(
        AppTexts.communityGuidelines,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: HomePageTheme.inkPrimary,
        ),
      ),
      content: Text(
        AppTexts.acceptGuidelinesBeforePublish,
        style: TextStyle(color: HomePageTheme.inkMuted, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(
            AppTexts.cancel,
            style: TextStyle(color: HomePageTheme.inkMuted),
          ),
        ),
        TextButton(
          onPressed: () async {
            final result = await Navigator.of(ctx).push<bool>(
              MaterialPageRoute(
                builder: (_) =>
                    const CommunityGuidelinesScreen(showAcceptButton: true),
              ),
            );
            if (result == true && ctx.mounted) {
              Navigator.pop(ctx, true);
            }
          },
          child: Text(
            AppTexts.reviewGuidelines,
            style: const TextStyle(
              color: AppColors.primary2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );

  if (accepted != true) return false;

  try {
    await service.acceptCommunityGuidelines();
    return true;
  } catch (_) {
    return false;
  }
}
