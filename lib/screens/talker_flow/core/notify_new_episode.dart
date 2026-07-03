import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

/// Queues an FCM broadcast to all app users when a talker publishes a new episode.
Future<void> notifyAllUsersOnNewEpisodeIfNeeded({
  required FirebaseFirestore firestore,
  required String publisherUserId,
  required PodcastEpisodePublishModel episode,
  required bool isNewDoc,
}) async {
  final isRssEpisode =
      episode.isFromRss || episode.contentType == ContentType.rss;
  if (!isNewDoc ||
      isRssEpisode ||
      episode.notificationsDisabled ||
      episode.title.trim().isEmpty) {
    return;
  }

  String? podcastName;
  try {
    final podcastDoc =
        await firestore.collection('podcasts').doc(publisherUserId).get();
    if (podcastDoc.exists) {
      podcastName = podcastDoc.data()?['podcastName'] as String?;
    }
  } catch (_) {}

  final queued = await NotificationService().queueAllUsersNewEpisode(
    publisherUserId: publisherUserId,
    episodeUuid: episode.uuid,
    episodeTitle: episode.title,
    podcastDisplayName: podcastName,
  );
  if (kDebugMode && !queued) {
    debugPrint('queueAllUsersNewEpisode: failed to queue broadcast.');
  }
}
