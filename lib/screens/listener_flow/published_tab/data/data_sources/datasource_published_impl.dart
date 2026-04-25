import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/datasorce_published.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class DataSourcePublishImpl extends DataSourcePublished {
  final FirebaseFirestore firebaseFirestore;

  DataSourcePublishImpl({required this.firebaseFirestore});

  @override
  Future<List<PodcastSeriesModel>> getAllPublished({
    String? currentUserId,
  }) async {
    try {
      final String? viewerId =
          currentUserId ?? FirebaseAuth.instance.currentUser?.uid;

      final podcastsSnapshot = await firebaseFirestore
          .collection("podcasts")
          .get();
      if (podcastsSnapshot.docs.isEmpty) return [];

      final List<PodcastSeriesModel> result = [];

      for (final podcastDoc in podcastsSnapshot.docs) {
        final Map<String, dynamic> podcastData = podcastDoc.data();
        final String ownerId = podcastDoc.id;

        final episodesSnapshot = await firebaseFirestore
            .collection("podcasts")
            .doc(ownerId)
            .collection("episodes_published")
            .get();

        final List<EpisodeModel> episodes = await Future.wait(
          episodesSnapshot.docs.map((epDoc) async {
            final Map<String, dynamic> epData = epDoc.data();
            epData['userId'] = (epData['userId'] ?? ownerId).toString();
            epData['uuid'] = (epData['uuid'] ?? epDoc.id).toString();

            if (viewerId != null && viewerId.isNotEmpty) {
              try {
                final userIntDoc = await epDoc.reference
                    .collection("interactions")
                    .doc(viewerId)
                    .get();
                if (userIntDoc.exists && userIntDoc.data() != null) {
                  final userData = userIntDoc.data() as Map<String, dynamic>;
                  epData['isLiked'] = userData['liked'] ?? false;
                  epData['isCommented'] = userData['commented'] ?? false;
                  epData['isReviewed'] = userData['reviewed'] ?? false;
                  epData['isViewed'] = userData['viewed'] ?? false;
                }
              } catch (e) {
                if (kDebugMode) {
                  print("object : $e");
                }
              }
            }

            try {
              final agg = await epDoc.reference
                  .collection("statistics")
                  .doc("aggregate")
                  .get();
              if (agg.exists && agg.data() != null) {
                final s = agg.data() as Map<String, dynamic>;
                epData['stats'] = {
                  'likes_count': s['likes_count'] ?? s['likesCount'],
                  'comments_count': s['comments_count'] ?? s['commentsCount'],
                  'reviews_count': s['reviews_count'] ?? s['reviewsCount'],
                  'shares_count': s['shares_count'] ?? s['sharesCount'],
                  'listeners_count':
                      s['listeners_count'] ?? s['listenersCount'],
                };

                epData['rating_sum'] = s['rating_sum'] ?? epData['rating_sum'];
                epData['rating_count'] =
                    s['rating_count'] ?? epData['rating_count'];
              }
            } catch (_) {}

            return EpisodeModel.fromJson(epData);
          }),
        );

        final Map<String, dynamic> seriesJson = {
          'uuid': ownerId,
          'name': podcastData['podcastName'] ?? podcastData['name'] ?? '',
          'description':
              podcastData['podcastDesc'] ?? podcastData['description'] ?? '',
          'popularityRank': podcastData['popularityRank']?.toString() ?? '0',
          'imageUrl':
              podcastData['podcastImage'] ?? podcastData['imageUrl'] ?? '',
          'genres':
              podcastData['genres'] ??
              (podcastData['podcastCategory'] != null
                  ? [podcastData['podcastCategory'].toString()]
                  : []),
          'userId': ownerId,
          'episodes': episodes.map((e) => e.toJson()).toList(),
          'rating_sum': podcastData['rating_sum'] ?? 0.0,
          'rating_count': podcastData['rating_count'] ?? 0,
          'rating': podcastData['rating'] ?? 0.0,
        };

        result.add(PodcastSeriesModel.fromJson(seriesJson));
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
        print("Error fetching published podcasts: $e");
      }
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
    final userInteractionRef = (viewerId != null && viewerId.isNotEmpty)
        ? episodeRef.collection("interactions").doc(viewerId)
        : null;

    final podcastRef = firebaseFirestore.collection("podcasts").doc(userId);

    await firebaseFirestore.runTransaction((tx) async {
      final normalized = field.trim().toLowerCase();

      if (normalized == 'channel_rate') {
        final double safeRating = (rating ?? 0).clamp(0.0, 5.0);
        if (viewerId == null || viewerId.isEmpty) return;
        if (safeRating <= 0) return;

        final channelRatingRef = podcastRef.collection("ratings").doc(viewerId);
        final channelRatingSnap = await tx.get(channelRatingRef);

        double previousRating = 0.0;
        bool hadRatedBefore = false;

        if (channelRatingSnap.exists) {
          previousRating =
              (channelRatingSnap.data()?['rating'] as num?)?.toDouble() ?? 0.0;
          hadRatedBefore = true;
        }

        tx.set(channelRatingRef, {
          'rating': safeRating,
          'userId': viewerId,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        tx.set(podcastRef, {
          'rating_sum': FieldValue.increment(safeRating - previousRating),
          'rating_count': FieldValue.increment(hadRatedBefore ? 0 : 1),
        }, SetOptions(merge: true));
        return;
      }

      final episodeSnap = await tx.get(episodeRef);
      final statsSnap = await tx.get(statsRef);
      DocumentSnapshot? userInteractionSnap;
      if (userInteractionRef != null) {
        userInteractionSnap = await tx.get(userInteractionRef);
      }

      Map<String, dynamic> inc(Map<String, dynamic> m) => {
        for (final e in m.entries) e.key: FieldValue.increment(e.value as num),
      };

      if (!episodeSnap.exists) {
        if (episode != null) {
          final base = episode.toJson();
          base['uuid'] = uuid;
          base['userId'] = userId;
          base['isFromRss'] = true;
          tx.set(episodeRef, base, SetOptions(merge: true));
        } else {
          tx.set(episodeRef, {
            'uuid': uuid,
            'userId': userId,
            'createdAt': FieldValue.serverTimestamp(),
            'isFromRss': true,
          }, SetOptions(merge: true));
        }
      }

      if (!statsSnap.exists) {
        tx.set(
          statsRef,
          const EpisodeStats().toJson()..addAll({
            'rating_sum': 0.0,
            'rating_count': 0,
            'completions_count': 0,
            'updated_at': FieldValue.serverTimestamp(),
          }),
          SetOptions(merge: true),
        );
      }

      if (normalized == 'view') {
        if (userInteractionSnap != null && userInteractionSnap.exists) {
          final alreadyViewed =
              (userInteractionSnap.data() as Map?)?['viewed'] == true;
          if (alreadyViewed) return;
        }

        if (userInteractionRef != null) {
          tx.set(userInteractionRef, {
            'viewed': true,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }

        tx.set(statsRef, inc({'listeners_count': 1}), SetOptions(merge: true));

        tx.set(episodeRef, {
          'stats': {'listeners_count': FieldValue.increment(1)},
          'interactions': {
            if (viewerId != null)
              'viewed_user_ids': FieldValue.arrayUnion([viewerId]),
          },
          'isViewed': true,
        }, SetOptions(merge: true));
        return;
      }

      if (normalized == 'like') {
        final bool isNowLiked = episode?.isLiked ?? true;
        final int delta = isNowLiked ? 1 : -1;

        if (userInteractionRef != null) {
          tx.set(userInteractionRef, {
            'liked': isNowLiked,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }

        tx.set(statsRef, inc({'likes_count': delta}), SetOptions(merge: true));

        tx.set(episodeRef, {
          'stats': {'likes_count': FieldValue.increment(delta)},
          'interactions': {
            if (viewerId != null)
              'liked_user_ids': isNowLiked
                  ? FieldValue.arrayUnion([viewerId])
                  : FieldValue.arrayRemove([viewerId]),
          },
          'isLiked': isNowLiked,
        }, SetOptions(merge: true));
        return;
      }

      if (normalized == 'completions') {
        if (userInteractionSnap != null && userInteractionSnap.exists) {
          final alreadyCompleted =
              (userInteractionSnap.data() as Map?)?['completed'] == true;
          if (alreadyCompleted) return;
        }

        if (userInteractionRef != null) {
          tx.set(userInteractionRef, {
            'completed': true,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }

        tx.set(
          statsRef,
          inc({'completions_count': 1}),
          SetOptions(merge: true),
        );
        return;
      }

      if (normalized == 'review') {
        final double safeRating = (rating ?? 0).clamp(0.0, 5.0);
        final String safeComment = (comment ?? '').trim();
        final String safeUsername = (username ?? 'User').trim();
        if (viewerId == null || viewerId.isEmpty) return;
        if (safeComment.isEmpty && safeRating <= 0) return;

        final reviewEntry = <String, dynamic>{
          'userId': viewerId,
          'username': safeUsername,
          'rating': safeRating,
          'comment': safeComment,
        };

        final bool hadReviewedBefore;
        final bool hadCommentedBefore;
        if (userInteractionSnap != null && userInteractionSnap.exists) {
          final userData = userInteractionSnap.data() as Map<String, dynamic>;
          hadReviewedBefore = userData['reviewed'] == true;
          hadCommentedBefore = userData['commented'] == true;
        } else {
          hadReviewedBefore = false;
          hadCommentedBefore = false;
        }

        final List<dynamic> existingReviewsRaw =
            (episodeSnap.data() is Map &&
                (episodeSnap.data() as Map)['reviews'] is List)
            ? (episodeSnap.data() as Map)['reviews'] as List
            : const [];

        double previousRating = 0.0;
        for (final r in existingReviewsRaw) {
          if (r is Map<String, dynamic> &&
              r['userId']?.toString() == viewerId) {
            final val = r['rating'];
            if (val is num) previousRating = val.toDouble();
            break;
          }
        }

        if (userInteractionRef != null) {
          tx.set(userInteractionRef, {
            'reviewed': true,
            'commented': true,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }

        tx.set(statsRef, {
          ...inc({
            if (!hadReviewedBefore) 'reviews_count': 1,
            if (!hadCommentedBefore) 'comments_count': 1,
            if (safeRating > 0) 'rating_sum': safeRating - previousRating,
            if (safeRating > 0 && !hadReviewedBefore) 'rating_count': 1,
          }),
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        final List<Map<String, dynamic>> cleaned = existingReviewsRaw
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e))
            .where((m) => m['userId']?.toString() != viewerId)
            .toList();
        cleaned.add(reviewEntry);

        tx.set(episodeRef, {
          'reviews': cleaned,
          'rating_sum': FieldValue.increment(
            safeRating > 0 ? (safeRating - previousRating) : 0,
          ),
          'rating_count': FieldValue.increment(
            safeRating > 0 && !hadReviewedBefore ? 1 : 0,
          ),
          'stats': {
            'reviews_count': FieldValue.increment(!hadReviewedBefore ? 1 : 0),
            'comments_count': FieldValue.increment(!hadCommentedBefore ? 1 : 0),
          },
          'interactions': {
            'reviewed_user_ids': FieldValue.arrayUnion([viewerId]),
            'commented_user_ids': FieldValue.arrayUnion([viewerId]),
          },
          'isReviewed': true,
          'isCommented': true,
        }, SetOptions(merge: true));

        if (safeRating > 0) {
          tx.set(podcastRef, {
            'rating_sum': FieldValue.increment(safeRating - previousRating),
            'rating_count': FieldValue.increment(!hadReviewedBefore ? 1 : 0),
          }, SetOptions(merge: true));
        }
        return;
      }
    });

    try {
      final episodeSnap = await firebaseFirestore
          .collection("podcasts")
          .doc(userId)
          .collection("episodes_published")
          .doc(uuid)
          .get();

      final bool notificationsDisabled =
          episodeSnap.data()?['notificationsDisabled'] ?? false;
      if (notificationsDisabled) return;

      final normalized = field.trim().toLowerCase();
      if (normalized == 'like' || normalized == 'review') {
        final episodeTitle = episodeSnap.data()?['title'] ?? "your episode";
        final interactorName = username ?? "Someone";

        String title = "";
        String body = "";

        if (normalized == 'like') {
          final bool isNowLiked = episode?.isLiked ?? true;
          if (!isNowLiked) return;
          title = "New Like!";
          body = "$interactorName liked your episode: $episodeTitle";
        } else if (normalized == 'review') {
          title = "New Review/Comment!";
          body = "$interactorName left a review on your episode: $episodeTitle";
        }

        if (title.isNotEmpty) {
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
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error sending interaction notification: $e");
      }
    }
  }
}
