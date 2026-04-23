import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/datasorce_published.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class DataSourcePublishImpl extends DataSourcePublished {
  final FirebaseFirestore firebaseFirestore;

  DataSourcePublishImpl({required this.firebaseFirestore});

  @override
  Future<List<PodcastSeriesModel>> getAllPublished() async {
    try {
      final snapshot = await firebaseFirestore.collection("podcasts").get();

      final List<PodcastSeriesModel> seriesList = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();

        if (data.containsKey('podcasts') || data.containsKey('podcastName')) {
          final Map<String, dynamic> seriesData = Map<String, dynamic>.from(
            data,
          );
          if (!seriesData.containsKey('uuid')) {
            seriesData['uuid'] = doc.id;
          }

          if (seriesData['podcasts'] is List) {
            for (var p in seriesData['podcasts']) {
              if (p is Map) {
                if (p['userId'] == null) p['userId'] = doc.id;
                p['source'] = "Published";
              }
            }
          }
          seriesList.add(PodcastSeriesModel.fromJson(seriesData));
        }

        final episodesPublishedSnapshot = await doc.reference
            .collection("episodes_published")
            .get();

        if (episodesPublishedSnapshot.docs.isNotEmpty) {
          final episodes = episodesPublishedSnapshot.docs.map((eDoc) {
            final eData = Map<String, dynamic>.from(eDoc.data());
            if (!eData.containsKey('uuid')) eData['uuid'] = eDoc.id;
            if (!eData.containsKey('userId')) eData['userId'] = doc.id;
            eData['source'] = "Published";
            return EpisodeModel.fromJson(eData);
          }).toList();

          final existingIndex = seriesList.indexWhere((s) => s.uuid == doc.id);
          if (existingIndex != -1) {
            final existingUuids = seriesList[existingIndex].episodes
                .map((e) => e.uuid)
                .toSet();
            for (var ep in episodes) {
              if (!existingUuids.contains(ep.uuid)) {
                seriesList[existingIndex].episodes.add(ep);
              }
            }
          } else {
            seriesList.add(
              PodcastSeriesModel(
                uuid: doc.id,
                name: data['podcastName'] ?? data['name'] ?? "Unknown Podcast",
                description: data['podcastDesc'] ?? data['description'] ?? "",
                popularityRank: "0",
                imageUrl: data['podcastImage'] ?? data[''] ?? "",
                episodes: episodes,
                genres: data['podcastCategory'] != null
                    ? [data['podcastCategory'].toString()]
                    : [],
              ),
            );
          }
        }
      }

      return seriesList;
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching published podcasts: $e');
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
      final currentUserId = userID ?? FirebaseAuth.instance.currentUser?.uid;

      if (currentUserId == null || uuid.isEmpty) return;

      final isOneTime =
          field == "viewers" || field == "completions" || field == "likes";

      final interactionRef = firebaseFirestore
          .collection("episode_interactions")
          .doc(uuid);

      final userInteractionRef = interactionRef
          .collection(field)
          .doc(currentUserId);

      /// ✅ REVIEW SYSTEM
      if (field == "reviews") {
        final reviewDoc = await userInteractionRef.get();
        final bool isNew = !reviewDoc.exists;
        double oldRating = 0;

        if (!isNew) {
          oldRating = (reviewDoc.data()?['rating'] as num?)?.toDouble() ?? 0;
        }

        await interactionRef.set({
          if (isNew) 'reviews_count': FieldValue.increment(1),
          'last_interaction': FieldValue.serverTimestamp(),
          'talkerId': userId,
        }, SetOptions(merge: true));

        /// حفظ الريفيو في episode_interactions
        await userInteractionRef.set({
          'userId': currentUserId,
          'username': username ?? 'Anonymous',
          'rating': rating ?? 0,
          'comment': comment ?? '',
          'createdAt': FieldValue.serverTimestamp(),
        });

        /// تحديث الحلقة (قائمة المراجعات والتقييم)
        await _updateEpisodeReview(
          talkerId: userId,
          episodeId: uuid,
          newRating: rating ?? 0,
          oldRating: oldRating,
          isNew: isNew,
          currentUserId: currentUserId,
          username: username,
          comment: comment,
        );

        /// تحديث البودكاست
        await _updatePodcastRatingFast(
          talkerId: userId,
          newRating: rating ?? 0,
          oldRating: oldRating,
          isNew: isNew,
        );
      }
      /// باقي الحالات (viewers, likes, completions, etc.)
      else {
        /// ✅ منع التكرار للحالات التي تتطلب ذلك
        if (isOneTime) {
          final exists = await userInteractionRef.get();
          if (exists.exists) return;
        }

        /// ✅ تحديث العداد العام
        await interactionRef.set({
          field: FieldValue.increment(1),
          'last_interaction': FieldValue.serverTimestamp(),
          'talkerId': userId,
        }, SetOptions(merge: true));

        if (isOneTime) {
          await userInteractionRef.set({
            'timestamp': FieldValue.serverTimestamp(),
            'userId': currentUserId,
          });
        }

        /// تحديث الحلقة counters
        await _updateEpisodeStats(userId, uuid, field);
      }

      if (kDebugMode) {
        print("✅ Updated $field for $uuid");
      }
    } catch (e) {
      if (kDebugMode) {
        print("❌ makeStatics error: $e");
      }
      rethrow;
    }
  }

  Future<void> _updateEpisodeReview({
    required String talkerId,
    required String episodeId,
    required double newRating,
    required double oldRating,
    required bool isNew,
    required String currentUserId,
    String? username,
    String? comment,
  }) async {
    final episodeRef = firebaseFirestore
        .collection("podcasts")
        .doc(talkerId)
        .collection("episodes_published")
        .doc(episodeId);

    final snap = await episodeRef.get();
    if (!snap.exists) return;

    final data = snap.data()!;

    final dynamic rawReviews = data['reviews'];
    List reviews = [];
    if (rawReviews is List) {
      reviews = List.from(rawReviews);
    }

    final index = reviews.indexWhere((r) => r is Map && r['userId'] == currentUserId);

    final reviewData = {
      'userId': currentUserId,
      'username': username ?? 'Anonymous',
      'rating': newRating,
      'comment': comment ?? '',
      'createdAt': DateTime.now().toIso8601String(),
    };

    if (index != -1) {
      reviews[index] = reviewData;
    } else {
      reviews.add(reviewData);
    }

    double sum = (data['rating_sum'] ?? 0).toDouble();
    int count = (data['rating_count'] ?? 0);

    if (isNew) {
      sum += newRating;
      count++;
    } else {
      sum = sum - oldRating + newRating;
    }

    await episodeRef.set({
      'reviews': reviews,
      'rating_sum': sum,
      'rating_count': count,
      'rating': count > 0 ? sum / count : 0,
    }, SetOptions(merge: true));
  }

  Future<void> _updatePodcastRatingFast({
    required String talkerId,
    required double newRating,
    required double oldRating,
    required bool isNew,
  }) async {
    final ref = firebaseFirestore.collection("podcasts").doc(talkerId);

    final snap = await ref.get();
    if (!snap.exists) return;

    final data = snap.data()!;

    double sum = (data['rating_sum'] ?? 0).toDouble();
    int count = (data['rating_count'] ?? 0);

    if (isNew) {
      sum += newRating;
      count++;
    } else {
      sum = sum - oldRating + newRating;
    }

    await ref.set({
      'rating_sum': sum,
      'rating_count': count,
      'rating': count > 0 ? sum / count : 0,
    }, SetOptions(merge: true));

    if (kDebugMode) {
      print("⭐ Podcast rating updated instantly");
    }
  }

  Future<void> _updateEpisodeStats(
    String talkerId,
    String uuid,
    String field,
  ) async {
    final ref = firebaseFirestore
        .collection("podcasts")
        .doc(talkerId)
        .collection("episodes_published")
        .doc(uuid);

    await ref.set({field: FieldValue.increment(1)}, SetOptions(merge: true));
  }
}
