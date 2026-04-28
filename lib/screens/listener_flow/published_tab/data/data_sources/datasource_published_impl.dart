import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/datasorce_published.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class DataSourcePublishImpl extends DataSourcePublished {
  final FirebaseFirestore firebaseFirestore;

  DataSourcePublishImpl({required this.firebaseFirestore});

  /// [_commitLike] return: no-op / applied without FCM / applied + notify talker once.
  static const int _likeCommitNoop = 0;
  static const int _likeCommitAppliedSilent = 1;
  static const int _likeCommitNotifyTalker = 2;

  @override
  Future<List<PodcastSeriesModel>> getAllPublished({
    String? currentUserId,
  }) async {
    try {
      final episodesSnapshot = await firebaseFirestore
          .collectionGroup("episodes_published")
          .limit(40)
          .get();

      if (episodesSnapshot.docs.isEmpty) return [];

      final Map<String, List<EpisodeModel>> episodesByPodcast = {};
      final Set<String> podcastIds = {};

      for (final doc in episodesSnapshot.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        final String ownerId =
            doc.reference.parent.parent?.id ?? data['userId'] ?? '';
        if (ownerId.isEmpty) continue;

        data['userId'] = ownerId;
        data['uuid'] = doc.id;
        final episode = EpisodeModel.fromJson(data);

        episodesByPodcast.putIfAbsent(ownerId, () => []).add(episode);
        podcastIds.add(ownerId);
      }

      final List<PodcastSeriesModel> result = [];
      final List<String> podcastIdsList = podcastIds.toList();

      for (var i = 0; i < podcastIdsList.length; i += 30) {
        final chunk = podcastIdsList.sublist(
          i,
          i + 30 > podcastIdsList.length ? podcastIdsList.length : i + 30,
        );

        final podcastsSnapshot = await firebaseFirestore
            .collection("podcasts")
            .where(FieldPath.documentId, whereIn: chunk)
            .get(const GetOptions(source: Source.serverAndCache));

        for (final podcastDoc in podcastsSnapshot.docs) {
          final podcastData = Map<String, dynamic>.from(podcastDoc.data());
          final ownerId = podcastDoc.id;
          final episodes = episodesByPodcast[ownerId] ?? [];

          final seriesJson = {
            ...podcastData,
            'uuid': ownerId,
            'userId': ownerId,
            'episodes': episodes.map((e) => e.toJson()).toList(),
          };
          result.add(PodcastSeriesModel.fromJson(seriesJson));
        }
      }

      return result;
    } catch (e) {
      if (kDebugMode) print("Forensic Error [Firestore]: $e");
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
    final String? viewerId = userID ?? FirebaseAuth.instance.currentUser?.uid;
    if (userId.isEmpty || uuid.isEmpty) return;

    final episodeRef = firebaseFirestore
        .collection("podcasts")
        .doc(userId)
        .collection("episodes_published")
        .doc(uuid);

    final statsRef = episodeRef.collection("statistics").doc("aggregate");
    final podcastRef = firebaseFirestore.collection("podcasts").doc(userId);

    final normalized = field.trim().toLowerCase();

    try {
      switch (normalized) {
        case 'view':
          await _commitView(episodeRef, statsRef, viewerId);
          return;
        case 'like':
          final likeNotify =
              await _commitLike(episodeRef, statsRef, viewerId);
          if (likeNotify == _likeCommitNotifyTalker) {
            await _sendInteractionNotification(
              userId,
              uuid,
              field,
              username,
              data: episode?.toJson(),
            );
          }
          return;
        case 'unlike':
          await _commitUnlike(episodeRef, statsRef, viewerId);
          return;
        case 'review':
          await _commitReview(
            episodeRef,
            statsRef,
            viewerId,
            username: username,
            comment: comment,
            rating: rating,
          );
          await _sendInteractionNotification(
            userId,
            uuid,
            field,
            username,
            data: episode?.toJson(),
          );
          return;
        case 'completions':
          await _commitCompletions(episodeRef, statsRef);
          return;
        case 'channel_rate':
          await _commitChannelRate(podcastRef, viewerId, rating);
          return;
        default:
          if (kDebugMode) {
            print("makeStatics: unhandled field '$field' (normalized: $normalized)");
          }
      }
    } catch (e) {
      if (kDebugMode) print("Statics update failed: $e");
    }
  }

  Future<void> _commitView(
    DocumentReference<Map<String, dynamic>> episodeRef,
    DocumentReference<Map<String, dynamic>> statsRef,
    String? viewerId,
  ) async {
    if (viewerId == null || viewerId.isEmpty) return;

    await firebaseFirestore.runTransaction((tx) async {
      final intRef = episodeRef.collection("interactions").doc(viewerId);
      final intSnap = await tx.get(intRef);
      if (intSnap.data()?["viewed"] == true) return;

      tx.set(
        intRef,
        {
          "viewed": true,
          "userId": viewerId,
          "updatedAt": FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        statsRef,
        {
          "listeners_count": FieldValue.increment(1),
          "updated_at": FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        episodeRef,
        {
          "stats": {"listeners_count": FieldValue.increment(1)},
        },
        SetOptions(merge: true),
      );
    });
  }

  /// New like applied: returns [_likeCommitNotifyTalker] the first time we should
  /// push for this listener+episode; after an unlike, returns [_likeCommitAppliedSilent]
  /// so toggling like/unlike/like does not spam (see `like_notification_sent`).
  Future<int> _commitLike(
    DocumentReference<Map<String, dynamic>> episodeRef,
    DocumentReference<Map<String, dynamic>> statsRef,
    String? viewerId,
  ) async {
    if (viewerId == null || viewerId.isEmpty) return _likeCommitNoop;

    return firebaseFirestore.runTransaction<int>((tx) async {
      final intRef = episodeRef.collection("interactions").doc(viewerId);
      final intSnap = await tx.get(intRef);
      final data = intSnap.data();
      if (data?["liked"] == true) return _likeCommitNoop;

      final alreadyNotified = data?["like_notification_sent"] == true;

      tx.set(
        intRef,
        {
          "liked": true,
          "userId": viewerId,
          "like_notification_sent": true,
          "updatedAt": FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        statsRef,
        {
          "likes_count": FieldValue.increment(1),
          "updated_at": FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        episodeRef,
        {
          "stats": {"likes_count": FieldValue.increment(1)},
        },
        SetOptions(merge: true),
      );
      return alreadyNotified
          ? _likeCommitAppliedSilent
          : _likeCommitNotifyTalker;
    });
  }

  /// Clears `liked` and decrements counts; no talker notification.
  Future<void> _commitUnlike(
    DocumentReference<Map<String, dynamic>> episodeRef,
    DocumentReference<Map<String, dynamic>> statsRef,
    String? viewerId,
  ) async {
    if (viewerId == null || viewerId.isEmpty) return;

    await firebaseFirestore.runTransaction((tx) async {
      final intRef = episodeRef.collection("interactions").doc(viewerId);
      final intSnap = await tx.get(intRef);
      if (intSnap.data()?["liked"] != true) return;

      tx.set(
        intRef,
        {
          "liked": false,
          "userId": viewerId,
          // Stops a later re-like from sending another talker push for this pair.
          "like_notification_sent": true,
          "updatedAt": FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        statsRef,
        {
          "likes_count": FieldValue.increment(-1),
          "updated_at": FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        episodeRef,
        {
          "stats": {"likes_count": FieldValue.increment(-1)},
        },
        SetOptions(merge: true),
      );
    });
  }

  Future<void> _commitReview(
    DocumentReference<Map<String, dynamic>> episodeRef,
    DocumentReference<Map<String, dynamic>> statsRef,
    String? viewerId, {
    String? username,
    String? comment,
    double? rating,
  }) async {
    if (viewerId == null || viewerId.isEmpty) return;
    final text = comment?.trim() ?? "";
    if (text.isEmpty) return;

    await firebaseFirestore.runTransaction((tx) async {
      final intRef = episodeRef.collection("interactions").doc(viewerId);
      final intSnap = await tx.get(intRef);
      final hadReview = intSnap.data()?["reviewed"] == true;

      tx.set(
        intRef,
        {
          "reviewed": true,
          "commented": true,
          "userId": viewerId,
          "username": username ?? "",
          "updatedAt": FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      final reviewRef = episodeRef.collection("reviews").doc(viewerId);
      tx.set(
        reviewRef,
        {
          "userId": viewerId,
          "username": username ?? "",
          "comment": text,
          "rating": (rating ?? 0.0).clamp(0.0, 5.0),
          "updatedAt": FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      if (!hadReview) {
        tx.set(
          statsRef,
          {
            "comments_count": FieldValue.increment(1),
            "reviews_count": FieldValue.increment(1),
            "updated_at": FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
        tx.set(
          episodeRef,
          {
            "stats": {
              "comments_count": FieldValue.increment(1),
              "reviews_count": FieldValue.increment(1),
            },
          },
          SetOptions(merge: true),
        );
      }
    });
  }

  Future<void> _commitCompletions(
    DocumentReference<Map<String, dynamic>> episodeRef,
    DocumentReference<Map<String, dynamic>> statsRef,
  ) async {
    final batch = firebaseFirestore.batch();
    batch.set(
      statsRef,
      {
        "completions_count": FieldValue.increment(1),
        "updated_at": FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    batch.set(
      episodeRef,
      {
        "stats": {"completions_count": FieldValue.increment(1)},
      },
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  Future<void> _commitChannelRate(
    DocumentReference<Map<String, dynamic>> podcastRef,
    String? viewerId,
    double? rating,
  ) async {
    await firebaseFirestore.runTransaction((tx) async {
      final double safeRating = (rating ?? 0).clamp(0.0, 5.0);
      if (viewerId == null || viewerId.isEmpty || safeRating <= 0) return;

      final channelRatingRef = podcastRef.collection("ratings").doc(viewerId);
      final channelRatingSnap = await tx.get(channelRatingRef);

      double previousRating = 0.0;
      var hadRatedBefore = false;

      if (channelRatingSnap.exists) {
        final data = channelRatingSnap.data();
        previousRating = (data?["rating"] as num?)?.toDouble() ?? 0.0;
        hadRatedBefore = true;
      }

      tx.set(
        channelRatingRef,
        {
          "rating": safeRating,
          "userId": viewerId,
          "updatedAt": FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        podcastRef,
        {
          "rating_sum": FieldValue.increment(safeRating - previousRating),
          "rating_count": FieldValue.increment(hadRatedBefore ? 0 : 1),
        },
        SetOptions(merge: true),
      );
    });
  }

  Future<void> _sendInteractionNotification(
    String userId,
    String uuid,
    String field,
    String? username, {
    Map? data,
  }) async {
    try {
      final normalized = field.trim().toLowerCase();
      if (normalized == 'like' || normalized == 'review') {
        final uname = username ?? '';
        final String title = normalized == 'like'
            ? AppTexts.notificationNewLikeTitle
            : AppTexts.newReviewCommentNotification;
        final String body = normalized == 'like'
            ? AppTexts.notificationNewLikeBody(uname)
            : AppTexts.notificationNewReviewBody(uname);

        await NotificationService().sendNotification(
          topic: "talker_$userId",
          title: title,
          body: body,
          data: {
            "type": "interaction",
            "episodeId": uuid,
            "userId": userId,
            "field": normalized,
          },
        );
      }
    } catch (e) {
      if (kDebugMode) print("Error sending notification: $e");
    }
  }
}
