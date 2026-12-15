import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/moderation/data/moderation_service.dart';
import 'package:liste/core/moderation/moderation_constants.dart';
import 'package:liste/core/moderation/presentation/report_sheet.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

enum ContentSafetyAction { reportPodcast, reportUser, blockUser, unblockUser }

/// Overflow / bottom-sheet menu for report & block on channel/creator surfaces.
Future<void> showContentSafetyMenu({
  required BuildContext context,
  required String targetUserId,
  String? podcastId,
  String? displayName,
}) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) {
    Toasts.displayToast(AppTexts.loginRequiredForAction);
    return;
  }
  if (uid == targetUserId) return;

  final service = sl<ModerationService>();
  final alreadyBlocked = await service.isUserBlocked(targetUserId);

  if (!context.mounted) return;

  final action = await showModalBottomSheet<ContentSafetyAction>(
    context: context,
    backgroundColor: HomePageTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: HomePageTheme.hairline,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 12),
              if (podcastId != null && podcastId.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: Text(AppTexts.reportPodcast),
                  onTap: () =>
                      Navigator.pop(ctx, ContentSafetyAction.reportPodcast),
                ),
              ListTile(
                leading: const Icon(Icons.person_off_outlined),
                title: Text(AppTexts.reportUser),
                onTap: () => Navigator.pop(ctx, ContentSafetyAction.reportUser),
              ),
              ListTile(
                leading: Icon(
                  alreadyBlocked
                      ? Icons.lock_open_rounded
                      : Icons.block_rounded,
                  color: alreadyBlocked ? AppColors.primary2 : Colors.redAccent,
                ),
                title: Text(
                  alreadyBlocked ? AppTexts.unblockUser : AppTexts.blockUser,
                  style: TextStyle(
                    color: alreadyBlocked
                        ? HomePageTheme.inkPrimary
                        : Colors.redAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () => Navigator.pop(
                  ctx,
                  alreadyBlocked
                      ? ContentSafetyAction.unblockUser
                      : ContentSafetyAction.blockUser,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  if (!context.mounted || action == null) return;

  switch (action) {
    case ContentSafetyAction.reportPodcast:
      await showReportSheet(
        context: context,
        targetType: ModerationConstants.targetTypePodcast,
        targetId: podcastId ?? targetUserId,
        targetUserId: targetUserId,
        podcastId: podcastId ?? targetUserId,
      );
      break;
    case ContentSafetyAction.reportUser:
      await showReportSheet(
        context: context,
        targetType: ModerationConstants.targetTypeUser,
        targetId: targetUserId,
        targetUserId: targetUserId,
        titleOverride: AppTexts.reportUser,
      );
      break;
    case ContentSafetyAction.blockUser:
      await confirmAndBlockUser(
        context: context,
        targetUserId: targetUserId,
        displayName: displayName,
      );
      break;
    case ContentSafetyAction.unblockUser:
      try {
        await service.unblockUser(targetUserId);
        Toasts.displayToast(AppTexts.userUnblockedSuccess);
      } catch (_) {
        Toasts.displayToast(AppTexts.unexpectedError);
      }
      break;
  }
}

Future<void> confirmAndBlockUser({
  required BuildContext context,
  required String targetUserId,
  String? displayName,
}) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) {
    Toasts.displayToast(AppTexts.loginRequiredForAction);
    return;
  }
  if (uid == targetUserId) {
    Toasts.displayToast(AppTexts.cannotBlockYourself);
    return;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: HomePageTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
      ),
      title: Text(
        AppTexts.blockUser,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: HomePageTheme.inkPrimary,
        ),
      ),
      content: Text(
        AppTexts.blockUserConfirmMessage(
          (displayName ?? '').trim().isEmpty ? AppTexts.user : displayName!,
        ),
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
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            AppTexts.blockUser,
            style: const TextStyle(
              color: Colors.redAccent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );

  if (confirmed != true) return;

  try {
    await sl<ModerationService>().blockUser(targetUserId);
    Toasts.displayToast(AppTexts.userBlockedSuccess);
  } on ModerationException catch (e) {
    Toasts.displayToast(
      e.code == 'self_block'
          ? AppTexts.cannotBlockYourself
          : AppTexts.unexpectedError,
    );
  } catch (_) {
    Toasts.displayToast(AppTexts.unexpectedError);
  }
}
