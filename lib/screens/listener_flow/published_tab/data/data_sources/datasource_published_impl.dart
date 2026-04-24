import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/datasorce_published.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class DataSourcePublishImpl extends DataSourcePublished {
  final FirebaseFirestore firebaseFirestore;

  DataSourcePublishImpl({required this.firebaseFirestore});

  List<String> _readUserIds(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      final value = source[key];
      if (value is List) {
        return value.map((e) => e.toString()).toList();
      }
    }
    return const [];
  }

  @override
  Future<List<PodcastSeriesModel>> getAllPublished({
    String? currentUserId,
  }) async {
    try {
      final podcastDocs = await firebaseFirestore.collection("podcasts").get();
      List<PodcastSeriesModel> allSeries = [];

      for (var doc in podcastDocs.docs) {
        final episodesSnapshot =
            await doc.reference.collection("episodes_published").get();

        if (episodesSnapshot.docs.isEmpty) continue;

        final List<EpisodeModel> episodes = episodesSnapshot.docs.map((epDoc) {
          final epData = epDoc.data();

          epData['uuid'] ??= epDoc.id;
          epData['userId'] ??= doc.id;

          /// =========================
          /// USER INTERACTIONS FLAGS
          /// =========================
          if (currentUserId != null) {
            final interactions =
                (epData['interactions'] as Map?)?.cast<String, dynamic>() ?? {};
            final likedUserIds = _readUserIds(interactions, [
              'liked_user_ids',
              'likedUserIds',
            ]);
            final commentedUserIds = _readUserIds(interactions, [
              'commented_user_ids',
              'commentedUserIds',
            ]);
            final reviewedUserIds = _readUserIds(interactions, [
              'reviewed_user_ids',
              'reviewedUserIds',
            ]);
            final viewedUserIds = _readUserIds(interactions, [
              'viewed_user_ids',
              'viewedUserIds',
            ]);

            epData['isLiked'] = likedUserIds.contains(currentUserId);
            epData['isCommented'] = commentedUserIds.contains(currentUserId);
            epData['isReviewed'] = reviewedUserIds.contains(currentUserId);
            epData['isViewed'] = viewedUserIds.contains(currentUserId);
          }

          return EpisodeModel.fromJson(epData);
        }).toList();

        final seriesData = doc.data();
        seriesData['uuid'] ??= doc.id;
        seriesData['userId'] ??= doc.id;

        seriesData['episodes'] = episodes.map((e) => e.toJson()).toList();

        allSeries.add(PodcastSeriesModel.fromJson(seriesData));
      }

      return allSeries;
    } catch (e) {
      if (kDebugMode) print("Error fetching all published: $e");
      return [];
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
    EpisodeModel? episode,
  }) async {
    try {
      final effectiveUserId = userID ?? FirebaseAuth.instance.currentUser?.uid;
      if (effectiveUserId == null) return;

      // Determine the target episode UUID and its author (userId)
      final String targetUuid = uuid.isNotEmpty ? uuid : (episode?.uuid ?? "");
      final String authorId = userId.isNotEmpty
          ? userId
          : (episode?.userId ?? "");

      if (targetUuid.isEmpty) {
        if (kDebugMode) print("makeStatics: Missing episode UUID.");
        return;
      }

      DocumentReference? docRef;

      // 1. Try direct path if author ID is known: podcasts/{authorId}/episodes_published/{uuid}
      if (authorId.isNotEmpty) {
        final epRef = firebaseFirestore
            .collection("podcasts")
            .doc(authorId)
            .collection("episodes_published")
            .doc(targetUuid);

        final doc = await epRef.get();
        if (doc.exists) {
          docRef = epRef;
        } else {
          // 2. Try searching by 'uuid' field within the author's collection
          final query = await firebaseFirestore
              .collection("podcasts")
              .doc(authorId)
              .collection("episodes_published")
              .where("uuid", isEqualTo: targetUuid)
              .limit(1)
              .get();

          if (query.docs.isNotEmpty) {
            docRef = query.docs.first.reference;
          }
        }
      }

      // 3. Last resort: Search via collectionGroup (requires index)
      if (docRef == null) {
        try {
          final groupQuery = await firebaseFirestore
              .collectionGroup("episodes_published")
              .where("uuid", isEqualTo: targetUuid)
              .limit(1)
              .get();

          if (groupQuery.docs.isNotEmpty) {
            docRef = groupQuery.docs.first.reference;
          }
        } catch (e) {
          if (kDebugMode)
            print(
              "makeStatics: collectionGroup failed (likely missing index): $e",
            );
        }
      }

      // 4. Create document if it doesn't exist (e.g. RSS episode being interacted with for the first time)
      if (docRef == null && authorId.isNotEmpty) {
        docRef = firebaseFirestore
            .collection("podcasts")
            .doc(authorId)
            .collection("episodes_published")
            .doc(targetUuid);
      }

      if (docRef == null) {
        if (kDebugMode)
          print(
            "makeStatics: Could not determine document reference for $targetUuid",
          );
        return;
      }

      // Fetch or initialize the document
      DocumentSnapshot snapshot = await docRef.get();
      if (!snapshot.exists) {
        if (episode != null) {
          // Initialize doc with episode data if provided
          await docRef.set(episode.toJson());
          snapshot = await docRef.get();
        } else {
          if (kDebugMode)
            print(
              "makeStatics: Document missing and no episode data to initialize it.",
            );
          return;
        }
      }

      final data = snapshot.data() as Map<String, dynamic>;
      final interactions =
          (data['interactions'] as Map?)?.cast<String, dynamic>() ?? {};

      final Map<String, dynamic> updates = {};

      switch (field.toLowerCase()) {
        case 'like':
          final likedIds = _readUserIds(interactions, [
            'liked_user_ids',
            'likedUserIds',
          ]);
          if (likedIds.contains(effectiveUserId)) {
            updates['stats.likes_count'] = FieldValue.increment(-1);
            updates['interactions.liked_user_ids'] = FieldValue.arrayRemove([
              effectiveUserId,
            ]);
          } else {
            updates['stats.likes_count'] = FieldValue.increment(1);
            updates['interactions.liked_user_ids'] = FieldValue.arrayUnion([
              effectiveUserId,
            ]);
          }
          break;
        case 'comment':
          updates['stats.comments_count'] = FieldValue.increment(1);
          updates['interactions.commented_user_ids'] = FieldValue.arrayUnion([
            effectiveUserId,
          ]);
          break;
        case 'share':
          updates['stats.shares_count'] = FieldValue.increment(1);
          break;
        case 'view':
        case 'listener':
          final viewedIds = _readUserIds(interactions, [
            'viewed_user_ids',
            'viewedUserIds',
          ]);
          if (!viewedIds.contains(effectiveUserId)) {
            updates['stats.listeners_count'] = FieldValue.increment(1);
            updates['interactions.viewed_user_ids'] = FieldValue.arrayUnion([
              effectiveUserId,
            ]);
          }
          break;
        case 'review':
        case 'reviews':
          final reviewedIds = _readUserIds(interactions, [
            'reviewed_user_ids',
            'reviewedUserIds',
          ]);
          final commentedIds = _readUserIds(interactions, [
            'commented_user_ids',
            'commentedUserIds',
          ]);

          if (!reviewedIds.contains(effectiveUserId)) {
            updates['stats.reviews_count'] = FieldValue.increment(1);
            updates['interactions.reviewed_user_ids'] = FieldValue.arrayUnion([
              effectiveUserId,
            ]);
          }

          if (!commentedIds.contains(effectiveUserId)) {
            updates['stats.comments_count'] = FieldValue.increment(1);
            updates['interactions.commented_user_ids'] = FieldValue.arrayUnion([
              effectiveUserId,
            ]);
          }

          if (rating != null) {
            updates['rating_sum'] = FieldValue.increment(rating);
            updates['rating_count'] = FieldValue.increment(1);

            updates['reviews'] = FieldValue.arrayUnion([
              {
                'userId': effectiveUserId,
                'username': username ?? 'User',
                'rating': rating,
                'comment': comment ?? '',
                'timestamp': DateTime.now().toIso8601String(),
              },
            ]);
          }
          break;
        case 'save':
          final savedIds = _readUserIds(interactions, [
            'saved_user_ids',
            'savedUserIds',
          ]);
          if (savedIds.contains(effectiveUserId)) {
            updates['interactions.saved_user_ids'] = FieldValue.arrayRemove([
              effectiveUserId,
            ]);
          } else {
            updates['interactions.saved_user_ids'] = FieldValue.arrayUnion([
              effectiveUserId,
            ]);
          }
          break;
      }

      if (updates.isNotEmpty) {
        await docRef.update(updates);
      }
    } catch (e) {
      if (kDebugMode) print("Error in makeStatics: $e");
    }
  }
}
