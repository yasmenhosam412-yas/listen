import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/moderation/data/moderation_service.dart';
import 'package:liste/core/moderation/episode_interaction_policy.dart';
import 'package:liste/core/moderation/moderation_constants.dart';
import 'package:liste/core/moderation/podcast_discovery_queries.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/datasorce_published.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/published_flags_store.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

/// Listener interaction writes for Spark (no Cloud Functions).
///
/// Trusted client writes: `interactions/{uid}`, `reviews/{uid}`,
/// `podcasts/{owner}/ratings/{uid}`, and existing `statistics/aggregate`
/// (already allowed; not a trusted source — do not expand its rules).
///
/// Not written by listeners (would need weak aggregate rules that cannot prove
/// interaction transitions): `episodes_published/{ep}.stats`,
/// `podcasts/{owner}.rating_sum` / `rating_count`. UI may keep optimistic
/// `episode.stats` locally; server denormalized counters stay owner-maintained
/// or stale until a trusted backend exists.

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
      // Legacy channels often omit moderationStatus (still public under rules).
      // Prefer unbound list + isPubliclyVisible; fall back to == published when
      // Security Rules deny the unbound query (removed / under_review present).
      List<QueryDocumentSnapshot<Map<String, dynamic>>> podcastDocs;
      try {
        podcastDocs = await PodcastDiscoveryQueries.loadDiscoverableChannelDocs(
          firebaseFirestore,
          options: const GetOptions(source: Source.server),
        );
      } catch (_) {
        podcastDocs = await PodcastDiscoveryQueries.loadDiscoverableChannelDocs(
          firebaseFirestore,
        );
      }

      if (podcastDocs.isEmpty) return [];

      Set<String> blockedRelationIds = {};
      final viewerId = currentUserId ?? FirebaseAuth.instance.currentUser?.uid;
      if (viewerId != null && viewerId.isNotEmpty) {
        try {
          blockedRelationIds = await sl<ModerationService>()
              .getAllBlockedRelationIds();
        } catch (e) {
          if (kDebugMode) print('blocked filter skipped: $e');
        }
      }

      final series = await Future.wait(
        podcastDocs.map((podcastDoc) async {
          try {
            final podcastData = podcastDoc.data();
            final moderationStatus =
                (podcastData[ModerationConstants.moderationStatusField] ?? '')
                    .toString();
            if (!ModerationConstants.isPubliclyVisible(
              moderationStatus.isEmpty ? null : moderationStatus,
            )) {
              return null;
            }
            if (blockedRelationIds.contains(podcastDoc.id)) {
              return null;
            }

            // Parent is published → episodes_published list is rules-readable.
            QuerySnapshot<Map<String, dynamic>> episodesSnap;
            try {
              episodesSnap = await podcastDoc.reference
                  .collection("episodes_published")
                  .get(const GetOptions(source: Source.server));
            } catch (_) {
              episodesSnap = await podcastDoc.reference
                  .collection("episodes_published")
                  .get();
            }
            final podcastName = (podcastData['podcastName'] ?? '')
                .toString()
                .trim();
            // Quota-only and other stray writes have no channel name.
            if (podcastName.isEmpty) return null;

            final episodes = <Map<String, dynamic>>[];
            for (final doc in episodesSnap.docs) {
              try {
                final data = Map<String, dynamic>.from(doc.data());
                final title = (data['title'] ?? '').toString().trim();
                final media = (data['mediaUrl'] ?? data['audioUrl'] ?? '')
                    .toString()
                    .trim();
                if (title.isEmpty && media.isEmpty) continue;
                final epStatus =
                    (data[ModerationConstants.moderationStatusField] ?? '')
                        .toString();
                if (epStatus == ModerationConstants.moderationRemoved) {
                  continue;
                }
                data['userId'] = podcastDoc.id;
                data['uuid'] = doc.id;
                data['podcastName'] = podcastName;
                episodes.add(EpisodeModel.fromJson(data).toJson());
              } catch (_) {}
            }

            return PodcastSeriesModel.fromJson({
              ...podcastData,
              'uuid': podcastDoc.id,
              'userId': podcastDoc.id,
              'episodes': episodes,
            });
          } catch (_) {
            return null;
          }
        }),
      );

      return series.whereType<PodcastSeriesModel>().toList();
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

    if (viewerId != null && viewerId.isNotEmpty && viewerId != userId) {
      try {
        final blocked = await sl<ModerationService>().isBlockedEitherWay(
          userId,
        );
        if (blocked) return;
      } catch (_) {}
    }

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
          final likeResult = await _commitLike(episodeRef, statsRef, viewerId);
          if (likeResult == _likeCommitNotifyTalker) {
            unawaited(
              _notifyOwner(
                kind: 'like',
                publisherId: userId,
                episodeId: uuid,
                title: AppTexts.notificationNewLikeTitle,
                body: AppTexts.notificationNewLikeBody(
                  (username ?? '').trim().isEmpty ? 'User' : username!.trim(),
                ),
              ),
            );
          }
          return;
        case 'unlike':
          await _commitUnlike(episodeRef, statsRef, viewerId);
          return;
        case 'review':
          final isNewReview = await _commitReview(
            episodeRef,
            statsRef,
            viewerId,
            username: username,
            comment: comment,
            rating: rating,
          );
          if (isNewReview) {
            unawaited(
              _notifyOwner(
                kind: 'comment',
                publisherId: userId,
                episodeId: uuid,
                title: AppTexts.newReviewCommentNotification,
                body: AppTexts.notificationNewReviewBody(
                  (username ?? '').trim().isEmpty ? 'User' : username!.trim(),
                ),
              ),
            );
          }
          return;
        case 'completions':
          await _commitCompletions(episodeRef, statsRef, viewerId);
          return;
        case 'channel_rate':
          await _commitChannelRate(podcastRef, viewerId, rating);
          return;
        default:
          if (kDebugMode) {
            print(
              "makeStatics: unhandled field '$field' (normalized: $normalized)",
            );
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

    final applied = await firebaseFirestore.runTransaction<bool>((tx) async {
      final intRef = episodeRef.collection("interactions").doc(viewerId);
      final intSnap = await tx.get(intRef);
      if (!EpisodeInteractionPolicy.shouldApplyView(intSnap.data())) {
        return false;
      }

      tx.set(intRef, {
        "viewed": true,
        "userId": viewerId,
        "updatedAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Soft mirror only (existing rules). Not trusted; not expanded.
      tx.set(statsRef, {
        "listeners_count": FieldValue.increment(1),
        "updated_at": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      // Intentionally no episode.stats write — listener cannot update episode
      // docs without opening weak aggregate permissions.
      return true;
    });
    if (applied) {
      await _writeFlags(
        episodeRef: episodeRef,
        viewerId: viewerId,
        viewed: true,
      );
    }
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

    final result = await firebaseFirestore.runTransaction<int>((tx) async {
      final intRef = episodeRef.collection("interactions").doc(viewerId);
      final intSnap = await tx.get(intRef);
      final data = intSnap.data();
      if (!EpisodeInteractionPolicy.shouldApplyLike(data)) {
        return _likeCommitNoop;
      }

      final alreadyNotified = data?["like_notification_sent"] == true;

      tx.set(intRef, {
        "liked": true,
        "userId": viewerId,
        "like_notification_sent": true,
        "updatedAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      tx.set(statsRef, {
        "likes_count": FieldValue.increment(1),
        "updated_at": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return alreadyNotified
          ? _likeCommitAppliedSilent
          : _likeCommitNotifyTalker;
    });
    if (result != _likeCommitNoop) {
      await _writeFlags(
        episodeRef: episodeRef,
        viewerId: viewerId,
        liked: true,
      );
    }
    return result;
  }

  /// Clears `liked` and decrements counts; no talker notification.
  Future<void> _commitUnlike(
    DocumentReference<Map<String, dynamic>> episodeRef,
    DocumentReference<Map<String, dynamic>> statsRef,
    String? viewerId,
  ) async {
    if (viewerId == null || viewerId.isEmpty) return;

    final applied = await firebaseFirestore.runTransaction<bool>((tx) async {
      final intRef = episodeRef.collection("interactions").doc(viewerId);
      final intSnap = await tx.get(intRef);
      if (!EpisodeInteractionPolicy.shouldApplyUnlike(intSnap.data())) {
        return false;
      }

      tx.set(intRef, {
        "liked": false,
        "userId": viewerId,
        // Stops a later re-like from sending another talker push for this pair.
        "like_notification_sent": true,
        "updatedAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      tx.set(statsRef, {
        "likes_count": FieldValue.increment(-1),
        "updated_at": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    });
    if (applied) {
      await _writeFlags(
        episodeRef: episodeRef,
        viewerId: viewerId,
        liked: false,
      );
    }
  }

  Future<bool> _commitReview(
    DocumentReference<Map<String, dynamic>> episodeRef,
    DocumentReference<Map<String, dynamic>> statsRef,
    String? viewerId, {
    String? username,
    String? comment,
    double? rating,
  }) async {
    if (viewerId == null || viewerId.isEmpty) return false;
    final text = comment?.trim() ?? "";
    if (text.isEmpty) return false;

    final shouldNotify = await firebaseFirestore.runTransaction<bool>((
      tx,
    ) async {
      final intRef = episodeRef.collection("interactions").doc(viewerId);
      final intSnap = await tx.get(intRef);
      final data = intSnap.data();
      final isNewReview =
          EpisodeInteractionPolicy.shouldIncrementReviewCounters(data);
      final alreadyNotified = data?["comment_notification_sent"] == true;

      tx.set(intRef, {
        "reviewed": true,
        "commented": true,
        "comment_notification_sent": true,
        "userId": viewerId,
        "username": username ?? "",
        "updatedAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final reviewRef = episodeRef.collection("reviews").doc(viewerId);
      tx.set(reviewRef, {
        "userId": viewerId,
        "username": username ?? "",
        "comment": text,
        "rating": (rating ?? 0.0).clamp(0.0, 5.0),
        "updatedAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (isNewReview) {
        tx.set(statsRef, {
          "comments_count": FieldValue.increment(1),
          "reviews_count": FieldValue.increment(1),
          "updated_at": FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      return isNewReview && !alreadyNotified;
    });
    await _writeFlags(
      episodeRef: episodeRef,
      viewerId: viewerId,
      reviewed: true,
      commented: true,
    );
    return shouldNotify;
  }

  /// Idempotent completion: `interactions/{uid}.completed` is authoritative.
  /// Soft `statistics/aggregate` increment only on first success. Does not
  /// write `episode.stats` (listener cannot update episode docs securely).
  /// User progress (`completed` collection via profile) is unchanged elsewhere.
  Future<void> _commitCompletions(
    DocumentReference<Map<String, dynamic>> episodeRef,
    DocumentReference<Map<String, dynamic>> statsRef,
    String? viewerId,
  ) async {
    if (viewerId == null || viewerId.isEmpty) return;

    await firebaseFirestore.runTransaction((tx) async {
      final intRef = episodeRef.collection("interactions").doc(viewerId);
      final intSnap = await tx.get(intRef);
      if (!EpisodeInteractionPolicy.shouldApplyCompletion(intSnap.data())) {
        return;
      }

      tx.set(intRef, {
        "completed": true,
        "userId": viewerId,
        "updatedAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      tx.set(statsRef, {
        "completions_count": FieldValue.increment(1),
        "updated_at": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  /// Stores the listener rating at `ratings/{uid}` only.
  ///
  /// Spark: `podcast.rating_sum` / `rating_count` are **not** updated from the
  /// client. Rules cannot bind those increments to this rating write, so we
  /// refuse to open weak channel-doc write permissions. Channel averages that
  /// read denormalized sum/count may stay stale until a trusted backend exists.
  /// Delta helpers remain for tests / future backend use.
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

      final delta = EpisodeInteractionPolicy.ratingDelta(
        previousRating: previousRating,
        nextRating: safeRating,
      );
      final countDelta = EpisodeInteractionPolicy.ratingCountDelta(
        hadRatedBefore: hadRatedBefore,
      );

      // Individual rating is trusted. Denormalized channel sum/count are not
      // written on Spark (see class doc). Delta stored for audit / future sync.
      tx.set(channelRatingRef, {
        "rating": safeRating,
        "userId": viewerId,
        "previousRating": previousRating,
        "ratingDelta": delta,
        "ratingCountDelta": countDelta,
        "updatedAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  Future<void> _writeFlags({
    required DocumentReference<Map<String, dynamic>> episodeRef,
    required String viewerId,
    bool? liked,
    bool? viewed,
    bool? reviewed,
    bool? commented,
  }) async {
    final publisherId = episodeRef.parent.parent?.id;
    if (publisherId == null || publisherId.isEmpty) return;
    try {
      await PublishedFlagsStore.doc(
        firebaseFirestore,
        viewerId: viewerId,
        publisherId: publisherId,
      ).set(
        PublishedFlagsStore.episodePatch(
          episodeUuid: episodeRef.id,
          liked: liked,
          viewed: viewed,
          reviewed: reviewed,
          commented: commented,
        ),
        SetOptions(merge: true),
      );
    } catch (e) {
      if (kDebugMode) print("published_flags write skipped: $e");
    }
  }

  Future<void> _notifyOwner({
    required String kind,
    required String publisherId,
    required String episodeId,
    required String title,
    required String body,
  }) {
    return NotificationService().notifyEpisodeInteraction(
      kind: kind,
      recipientId: publisherId,
      publisherId: publisherId,
      episodeId: episodeId,
      title: title,
      body: body,
    );
  }
}
