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
      final snapshot = await firebaseFirestore
          .collection("podcasts")
          .get();

      final List<PodcastSeriesModel> seriesList = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();

        if (data.containsKey('podcasts') || data.containsKey('podcastName')) {
          final Map<String, dynamic> seriesData = Map<String, dynamic>.from(
              data);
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
            final existingUuids = seriesList[existingIndex].episodes.map((
                e) => e.uuid).toSet();
            for (var ep in episodes) {
              if (!existingUuids.contains(ep.uuid)) {
                seriesList[existingIndex].episodes.add(ep);
              }
            }
          } else {
            seriesList.add(PodcastSeriesModel(
              uuid: doc.id,
              name: data['podcastName'] ?? data['name'] ?? "Unknown Podcast",
              description: data['podcastDesc'] ?? data['description'] ?? "",
              popularityRank: "0",
              imageUrl: data['podcastImage'] ?? data[''] ?? "",
              episodes: episodes,
              genres: data['podcastCategory'] != null ? [
                data['podcastCategory'].toString()
              ] : [],
            ));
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
      final currentUserId =
          userID ?? FirebaseAuth.instance.currentUser?.uid;

      if (currentUserId == null || uuid.isEmpty) return;

      final isOneTime =
          field == "viewers" ||
              field == "completions" ||
              field == "likes";

      final interactionRef = firebaseFirestore
          .collection("episode_interactions")
          .doc(uuid);

      final userInteractionRef =
      interactionRef.collection(field).doc(currentUserId);

      if (isOneTime) {
        final exists = await userInteractionRef.get();
        if (exists.exists) return;
      }

      await interactionRef.set({
        field: FieldValue.increment(1),
        'last_interaction': FieldValue.serverTimestamp(),
        'talkerId': userId, // Store the talkerId for efficient batch queries
      }, SetOptions(merge: true));

      if (field == "reviews") {
        await userInteractionRef.set({
          'userId': currentUserId,
          'username': username ?? 'Anonymous',
          'rating': rating ?? 0,
          'comment': comment ?? '',
          'createdAt': FieldValue.serverTimestamp(),
        });

        await interactionRef.set({
          'reviews_count': FieldValue.increment(1),
        }, SetOptions(merge: true));
      } else if (isOneTime) {
        await userInteractionRef.set({
          'timestamp': FieldValue.serverTimestamp(),
          'userId': currentUserId,
        });
      }

      final talkerId = userId;

      if (talkerId.isEmpty) return;

      final episodeRef = firebaseFirestore
          .collection("podcasts")
          .doc(talkerId)
          .collection("episodes_published")
          .doc(uuid);

      final episodeSnap = await episodeRef.get();

      if (episodeSnap.exists) {
        final data = episodeSnap.data() as Map<String, dynamic>;

        _updateStatsMap(
          data,
          field,
          currentUserId,
          username,
          rating,
          comment,
        );

        await episodeRef.update(data);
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


  void _updateStatsMap(Map<String, dynamic> data,
      String field,
      String currentUserId,
      String? username,
      double? rating,
      String? comment,) {
    if (field == "viewers") {
      data['viewers'] = (data['viewers'] ?? 0) + 1;
    } else if (field == "completions") {
      data['completions'] = (data['completions'] ?? 0) + 1;
    } else if (field == "reviews") {
      List<dynamic> reviews = List<dynamic>.from(data['reviews'] ?? []);
      final existingIndex = reviews.indexWhere((r) =>
      r['userId'] == currentUserId);

      final reviewData = {
        'userId': currentUserId,
        'username': username ?? 'Anonymous',
        'rating': rating ?? 0.0,
        'comment': comment ?? '',
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      };

      if (existingIndex != -1) {
        reviews[existingIndex] = reviewData;
      } else {
        reviews.add(reviewData);
        data['reviews_count'] = (data['reviews_count'] ?? 0) + 1;
      }
      data['reviews'] = reviews;
    } else {
      data[field] = (data[field] ?? 0) + 1;
    }
  }
}
