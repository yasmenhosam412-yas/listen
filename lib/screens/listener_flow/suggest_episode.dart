import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/services/episode_broadcast_quota.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

Future<void> suggestEpisodeToEveryone(
  BuildContext context,
  EpisodeModel episode,
) async {
  if (!episode.hasPlayableMedia || episode.title.trim().isEmpty) {
    Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
    return;
  }

  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null || uid.isEmpty) return;

  final remaining = await NotificationService()
      .remainingDailyListenerSuggestions(uid);
  if (!context.mounted) return;

  if (remaining <= 0) {
    Toasts.displayToast(
      AppTexts.listenerSuggestDailyLimit(ListenerSuggestQuota.maxPerDay),
    );
    return;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(AppTexts.suggestToEveryoneTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppTexts.suggestToEveryoneMessage(episode.title.trim())),
            const SizedBox(height: 10),
            Text(
              AppTexts.listenerSuggestRemaining(
                remaining,
                ListenerSuggestQuota.maxPerDay,
              ),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary2,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppTexts.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppTexts.listenerSuggestSend),
          ),
        ],
      );
    },
  );
  if (confirmed != true || !context.mounted) return;

  HapticFeedback.lightImpact();
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(
      child: CircularProgressIndicator(color: AppColors.primary2),
    ),
  );

  NewEpisodeNotifyResult result;
  try {
    result = await NotificationService().queueListenerSuggestion(
      episodeUuid: episode.uuid,
      episodeTitle: episode.title,
      channelId: episode.userId,
      contentType: episode.contentType.name,
    );
  } finally {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  switch (result) {
    case NewEpisodeNotifyResult.queued:
      Toasts.displayToast(AppTexts.listenerSuggestSuccess);
    case NewEpisodeNotifyResult.alreadyQueued:
      Toasts.displayToast(AppTexts.listenerSuggestAlreadySent);
    case NewEpisodeNotifyResult.quotaExceeded:
      Toasts.displayToast(
        AppTexts.listenerSuggestDailyLimit(ListenerSuggestQuota.maxPerDay),
      );
    case NewEpisodeNotifyResult.failed:
      Toasts.displayToast(AppTexts.listenerSuggestFailed);
    case NewEpisodeNotifyResult.skipped:
      break;
  }
}
