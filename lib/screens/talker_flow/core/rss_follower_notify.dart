import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/talker_flow/core/notify_new_episode.dart';

/// Pushes follower notifications for brand-new RSS items (not the full history).
///
/// Uses `podcasts/{uid}.rssNotifyLatestUuid` as a cursor so the first sync only
/// bootstraps, and later syncs notify items that appear above that cursor.
abstract final class RssFollowerNotify {
  static const int maxNotifiesPerSync = 5;

  static Future<void> registerFeed({
    required String publisherUserId,
    required String feedUrl,
    FirebaseFirestore? firestore,
  }) async {
    final uid = publisherUserId.trim();
    final url = feedUrl.trim();
    if (uid.isEmpty || url.isEmpty) return;
    final db = firestore ?? FirebaseFirestore.instance;
    try {
      await db.collection('podcasts').doc(uid).set({
        'rssFeedUrl': url,
      }, SetOptions(merge: true));
      await db.collection('rss_feeds').doc(uid).set({
        'publisherUserId': uid,
        'feedUrl': url,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      if (kDebugMode) debugPrint('RssFollowerNotify.registerFeed: $e');
    }
  }

  /// [parsedNewestFirst] should be feed order (newest first), already listable.
  static Future<void> syncNewEpisodes({
    required String publisherUserId,
    required String feedUrl,
    required List<EpisodeModel> parsedNewestFirst,
    FirebaseFirestore? firestore,
  }) async {
    final uid = publisherUserId.trim();
    final url = feedUrl.trim();
    if (uid.isEmpty || url.isEmpty) return;

    final listable = [
      for (final episode in parsedNewestFirst)
        if (episode.isListableEpisode) episode,
    ];
    if (listable.isEmpty) {
      await registerFeed(publisherUserId: uid, feedUrl: url, firestore: firestore);
      return;
    }

    final db = firestore ?? FirebaseFirestore.instance;
    final podcastRef = db.collection('podcasts').doc(uid);

    try {
      final snap = await podcastRef.get();
      final data = snap.data() ?? <String, dynamic>{};
      final lastUuid = (data['rssNotifyLatestUuid'] ?? '').toString().trim();
      final watermarkMs = (data['rssNotifyWatermarkMs'] as num?)?.toInt();

      await registerFeed(publisherUserId: uid, feedUrl: url, firestore: db);

      if (lastUuid.isEmpty && watermarkMs == null) {
        final newest = listable.first;
        await podcastRef.set({
          'rssFeedUrl': url,
          'rssNotifyLatestUuid': newest.uuid,
          'rssNotifyWatermarkMs':
              newest.publishedAt?.millisecondsSinceEpoch ??
              DateTime.now().millisecondsSinceEpoch,
        }, SetOptions(merge: true));
        await db.collection('rss_feeds').doc(uid).set({
          'publisherUserId': uid,
          'feedUrl': url,
          'latestUuid': newest.uuid,
          'watermarkMs':
              newest.publishedAt?.millisecondsSinceEpoch ??
              DateTime.now().millisecondsSinceEpoch,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        return;
      }

      final toNotify = <EpisodeModel>[];
      for (final episode in listable) {
        if (lastUuid.isNotEmpty && episode.uuid == lastUuid) break;
        final ms = episode.publishedAt?.millisecondsSinceEpoch;
        if (watermarkMs != null && ms != null && ms <= watermarkMs) break;
        toNotify.add(episode);
        if (toNotify.length >= maxNotifiesPerSync) break;
      }

      for (final episode in toNotify) {
        final result = await notifyRssEpisodeToFollowers(
          publisherUserId: uid,
          episodeUuid: episode.uuid,
          episodeTitle: episode.title,
          firestore: db,
        );
        if (kDebugMode) {
          debugPrint(
            'RssFollowerNotify: ${episode.uuid} → $result',
          );
        }
      }

      final newest = listable.first;
      final newestMs = newest.publishedAt?.millisecondsSinceEpoch ??
          watermarkMs ??
          DateTime.now().millisecondsSinceEpoch;
      await podcastRef.set({
        'rssFeedUrl': url,
        'rssNotifyLatestUuid': newest.uuid,
        'rssNotifyWatermarkMs': newestMs,
      }, SetOptions(merge: true));
      await db.collection('rss_feeds').doc(uid).set({
        'publisherUserId': uid,
        'feedUrl': url,
        'latestUuid': newest.uuid,
        'watermarkMs': newestMs,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('RssFollowerNotify.syncNewEpisodes: $e\n$st');
      }
    }
  }
}
