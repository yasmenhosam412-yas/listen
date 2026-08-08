import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/services/episode_broadcast_quota.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

/// Manually announce a published episode to all listeners (weekly quota applies).
Future<NewEpisodeNotifyResult> announceEpisodeToAllUsers({
  required String publisherUserId,
  required PodcastEpisodePublishModel episode,
  FirebaseFirestore? firestore,
  String? notificationTitle,
  String? notificationBody,
}) async {
  final db = firestore ?? FirebaseFirestore.instance;
  final isRssEpisode =
      episode.isFromRss || episode.contentType == ContentType.rss;
  if (isRssEpisode || episode.title.trim().isEmpty) {
    return NewEpisodeNotifyResult.skipped;
  }

  String? podcastName;
  try {
    final podcastDoc = await db.collection('podcasts').doc(publisherUserId).get();
    if (podcastDoc.exists) {
      podcastName = podcastDoc.data()?['podcastName'] as String?;
    }
  } catch (_) {}

  final result = await NotificationService().queueAllUsersNewEpisode(
    publisherUserId: publisherUserId,
    episodeUuid: episode.uuid,
    episodeTitle: episode.title,
    podcastDisplayName: podcastName,
    notificationTitle: notificationTitle,
    notificationBody: notificationBody,
  );

  switch (result) {
    case NewEpisodeNotifyResult.queued:
      Toasts.displayToast(AppTexts.episodeAnnounceSuccess);
    case NewEpisodeNotifyResult.alreadyQueued:
      Toasts.displayToast(AppTexts.episodeAnnounceAlreadySent);
    case NewEpisodeNotifyResult.quotaExceeded:
      Toasts.displayToast(
        AppTexts.episodeBroadcastWeeklyLimit(EpisodeBroadcastQuota.maxPerWeek),
      );
    case NewEpisodeNotifyResult.failed:
      Toasts.displayToast(AppTexts.episodeAnnounceFailed);
      if (kDebugMode) {
        debugPrint('announceEpisodeToAllUsers: failed to queue broadcast.');
      }
    case NewEpisodeNotifyResult.skipped:
      break;
  }

  return result;
}
