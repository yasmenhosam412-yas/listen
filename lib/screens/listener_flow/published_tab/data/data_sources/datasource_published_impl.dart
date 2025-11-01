import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/datasorce_published.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

class DataSourcePublishImpl extends DataSourcePublished {
  final FirebaseFirestore firebaseFirestore;

  DataSourcePublishImpl({required this.firebaseFirestore});

  @override
  Future<List<PodcastEpisodePublishModel>> getAllPublished() async {
    try {
      final snapshot = await firebaseFirestore
          .collection("episodes_published")
          .get();

      final List<PodcastEpisodePublishModel> episodes = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final List<dynamic> podcasts = data['podcasts'] ?? [];

        for (var podcast in podcasts) {
          episodes.add(
            PodcastEpisodePublishModel.fromJson(
              Map<String, dynamic>.from(podcast),
            ),
          );
        }
      }

      return episodes;
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching published episodes: $e');
      }
      rethrow;
    }
  }

  @override
  Future<void> makeStatics(
    String userId,
    String uuid,
    String field, {
    double? rating,
    String? comment,
    String? username,
    String? userID,
  }) async {
    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (currentUserId == null) return;

      final viewsDoc = firebaseFirestore
          .collection("episode_views")
          .doc(uuid)
          .collection("viewers")
          .doc(currentUserId);

      final viewedSnapshot = await viewsDoc.get();

      if (viewedSnapshot.exists && field == "viewers") {
        if (kDebugMode) print("User already viewed this episode.");
        return;
      }

      await firebaseFirestore.runTransaction((transaction) async {
        final docRef = firebaseFirestore
            .collection("episodes_published")
            .doc(userId);

        final snapshot = await transaction.get(docRef);
        if (!snapshot.exists) {
          throw Exception("User $userId not found in episodes_published");
        }

        final data = snapshot.data() ?? {};

        final podcastsRaw = data['podcasts'];
        if (podcastsRaw is! List) {
          throw Exception("Invalid structure: 'podcasts' should be a List");
        }

        final List<Map<String, dynamic>> podcasts = podcastsRaw
            .map((p) => Map<String, dynamic>.from(p as Map))
            .toList();

        final index = podcasts.indexWhere((p) => p['uuid']?.toString() == uuid);
        if (index == -1) {
          throw Exception("Podcast with uuid $uuid not found for user $userId");
        }

        final podcast = Map<String, dynamic>.from(podcasts[index]);

        if (field == "viewers") {
          final currentValue = (podcast['viewers'] ?? 0) as int;
          podcast['viewers'] = currentValue + 1;

          await viewsDoc.set({'viewedAt': FieldValue.serverTimestamp()});
        } else if (field == "reviews") {
          final currentReviewCount = (podcast['reviews_count'] ?? 0) as int;
          podcast['reviews_count'] = currentReviewCount + 1;

          final reviewsRaw = podcast['reviews'];
          List<Map<String, dynamic>> reviews = [];

          if (reviewsRaw is Iterable) {
            reviews = reviewsRaw
                .map((r) => Map<String, dynamic>.from(r as Map))
                .toList();
          }

          final reviewData = {
            'userId': currentUserId,
            'username': username ?? 'Anonymous',
            'rating': rating ?? 0.0,
            'comment': comment ?? '',
            'createdAt': DateTime.now().toUtc(),
          };

          final existingIndex = reviews.indexWhere(
            (r) => r['userId'] == currentUserId,
          );

          if (existingIndex != -1) {
            reviews[existingIndex] = reviewData;
          } else {
            reviews.add(reviewData);
          }

          podcast['reviews'] = reviews;
        } else {
          final currentValue = (podcast[field] ?? 0) as int;
          podcast[field] = currentValue + 1;
        }

        podcasts[index] = podcast;
        transaction.update(docRef, {'podcasts': podcasts});
      });

      if (kDebugMode) {
        print('✅ Updated $field for $uuid (by user $currentUserId)');
      }
    } catch (e) {
      if (kDebugMode) print('❌ Error updating $field for $uuid: $e');
      rethrow;
    }
  }
}
