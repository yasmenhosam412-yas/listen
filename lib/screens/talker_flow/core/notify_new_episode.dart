import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/services/episode_broadcast_quota.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

Future<String?> _podcastDisplayName(
  String publisherUserId,
  FirebaseFirestore db,
) async {
  try {
    final podcastDoc = await db
        .collection('podcasts')
        .doc(publisherUserId)
        .get();
    if (podcastDoc.exists) {
      return podcastDoc.data()?['podcastName'] as String?;
    }
  } catch (_) {}
  return null;
}

bool _shouldAutoNotifyEpisode(PodcastEpisodePublishModel episode) {
  if (episode.title.trim().isEmpty) return false;
  if (episode.isFromRss || episode.contentType == ContentType.rss) {
    return false;
  }
  final visibility = episode.visibility.trim().toLowerCase();
  if (visibility == 'private' || visibility == 'unlisted') return false;
  final scheduled = episode.scheduledAtMs;
  if (scheduled != null && scheduled > DateTime.now().millisecondsSinceEpoch) {
    return false;
  }
  return true;
}

/// Notify every listener that a talker just created their channel.
Future<NewEpisodeNotifyResult> notifyNewChannelToAllUsers({
  required String publisherUserId,
  required String channelName,
}) {
  return NotificationService().queueAllUsersNewChannel(
    publisherUserId: publisherUserId,
    channelName: channelName,
  );
}

/// Notify every listener when a talker publishes a new episode.
/// Does not consume the weekly announce quota and does not show a toast.
Future<NewEpisodeNotifyResult> notifyPublishedEpisodeToAllUsers({
  required String publisherUserId,
  required PodcastEpisodePublishModel episode,
  FirebaseFirestore? firestore,
}) async {
  if (!_shouldAutoNotifyEpisode(episode)) {
    return NewEpisodeNotifyResult.skipped;
  }
  final db = firestore ?? FirebaseFirestore.instance;
  final podcastName = await _podcastDisplayName(publisherUserId, db);
  return NotificationService().queueAllUsersNewEpisode(
    publisherUserId: publisherUserId,
    episodeUuid: episode.uuid,
    episodeTitle: episode.title,
    podcastDisplayName: podcastName,
    consumeQuota: false,
  );
}

Future<NewEpisodeNotifyResult> announceEpisodeToAllUsers({
  required String publisherUserId,
  required PodcastEpisodePublishModel episode,
  FirebaseFirestore? firestore,
  String? notificationTitle,
  String? notificationBody,
}) async {
  final db = firestore ?? FirebaseFirestore.instance;
  if (episode.title.trim().isEmpty) {
    return NewEpisodeNotifyResult.skipped;
  }
  if (episode.isFromRss) {
    try {
      await db
          .collection('podcasts')
          .doc(publisherUserId)
          .collection('episodes_published')
          .doc(episode.uuid)
          .set(episode.toFirestoreDocument(), SetOptions(merge: true));
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          'announceEpisodeToAllUsers: failed to persist RSS episode: $e',
        );
      }
    }
  }

  final podcastName = await _podcastDisplayName(publisherUserId, db);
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
