import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/data_sources/talker_data_source.dart';

class TalkerDataSourceImpl extends TalkerDataSource {
  final FirebaseFirestore firebaseFirestore;
  final FirebaseAuth firebaseAuth;

  TalkerDataSourceImpl({
    required this.firebaseFirestore,
    required this.firebaseAuth,
  });

  @override
  Future<List<PodcastEpisodePublishModel>> getUserPublished() async {
    try {
      final userId = firebaseAuth.currentUser?.uid;
      if (userId == null) throw Exception("User not logged in");

      final querySnapshot = await firebaseFirestore
          .collection("podcasts")
          .doc(userId)
          .collection("episodes_published")
          .get();

      if (querySnapshot.docs.isEmpty) {
        return [];
      }

      final List<PodcastEpisodePublishModel> episodes = await Future.wait(
        querySnapshot.docs.map((doc) async {
          final data = doc.data();
          
          final userIntDoc = await doc.reference
              .collection("interactions")
              .doc(userId)
              .get();

          if (userIntDoc.exists) {
            final userData = userIntDoc.data() as Map<String, dynamic>;
            data['isLiked'] = userData['liked'] ?? false;
            data['isCommented'] = userData['commented'] ?? false;
            data['isReviewed'] = userData['reviewed'] ?? false;
            data['isViewed'] = userData['viewed'] ?? false;
          }

          // Prefer the aggregate statistics subcollection when available.
          try {
            final agg = await doc.reference
                .collection("statistics")
                .doc("aggregate")
                .get();
            if (agg.exists && agg.data() != null) {
              final s = agg.data() as Map<String, dynamic>;
              data['stats'] = {
                'likes_count': s['likes_count'] ?? s['likesCount'],
                'comments_count': s['comments_count'] ?? s['commentsCount'],
                'reviews_count': s['reviews_count'] ?? s['reviewsCount'],
                'shares_count': s['shares_count'] ?? s['sharesCount'],
                'listeners_count': s['listeners_count'] ?? s['listenersCount'],
              };
              data['rating_sum'] = s['rating_sum'] ?? data['rating_sum'];
              data['rating_count'] = s['rating_count'] ?? data['rating_count'];
            }
          } catch (_) {
            // Best-effort only.
          }

          // Ensure uuid is present (doc id is uuid in most cases).
          data['uuid'] = (data['uuid'] ?? doc.id).toString();

          return PodcastEpisodePublishModel.fromJson(data);
        }),
      );

      return episodes;
    } catch (e) {
      if (kDebugMode) {
        print("Error fetching user podcasts: $e");
      }
      return [];
    }
  }

  @override
  Future<void> deleteEpisode(String id) async {
    try {
      final userId = firebaseAuth.currentUser?.uid;
      if (userId == null) return;

      await firebaseFirestore
          .collection("podcasts")
          .doc(userId)
          .collection("episodes_published")
          .doc(id)
          .delete();
          
    } catch (e) {
      if (kDebugMode) {
        print("Error delete user podcasts: $e");
      }
    }
  }

  @override
  Future<void> updateEpisode(PodcastEpisodePublishModel episode) async {
    try {
      final userId = firebaseAuth.currentUser?.uid;
      if (userId == null) throw Exception("User not logged in");

      final docRef = firebaseFirestore
          .collection("podcasts")
          .doc(userId)
          .collection("episodes_published")
          .doc(episode.uuid);

      final existingSnap = await docRef.get();

      // Use doc(uuid).set(..., merge: true) to support RSS items that don't have a doc yet.
      await docRef.set(episode.toJson(), SetOptions(merge: true));

      final isNewDoc = !existingSnap.exists;
      final isRssEpisode =
          episode.isFromRss || episode.contentType == ContentType.rss;
      if (isNewDoc &&
          !isRssEpisode &&
          !episode.notificationsDisabled &&
          episode.title.trim().isNotEmpty) {
        String? podcastName;
        try {
          final podcastDoc =
              await firebaseFirestore.collection("podcasts").doc(userId).get();
          if (podcastDoc.exists) {
            podcastName = podcastDoc.data()?['podcastName'] as String?;
          }
        } catch (_) {}

        final sent = await NotificationService().notifySubscribersNewEpisode(
          publisherUserId: userId,
          episodeUuid: episode.uuid,
          episodeTitle: episode.title,
          podcastDisplayName: podcastName,
        );
        if (kDebugMode && !sent) {
          debugPrint(
            'notifySubscribersNewEpisode (updateEpisode): push relay failed.',
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error updating episode: $e");
      }
      throw e;
    }
  }
}
