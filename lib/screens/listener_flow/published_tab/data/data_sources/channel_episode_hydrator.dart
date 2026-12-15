import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:liste/core/moderation/moderation_constants.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/published_flags_store.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

/// Loads per-episode interaction flags for a published channel.
class ChannelEpisodeHydrator {
  ChannelEpisodeHydrator({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const int maxInteractionUuidsPerPass = 48;
  static const int chunkSize = 8;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _episodesCol(String publisherId) {
    return _firestore
        .collection('podcasts')
        .doc(publisherId)
        .collection('episodes_published');
  }

  DocumentReference<Map<String, dynamic>> _episodeDoc(
    String publisherId,
    String uuid,
  ) {
    return _episodesCol(publisherId).doc(uuid);
  }

  /// Live list for one channel. Returns null if the server read failed so
  /// callers can keep whatever episodes they already have.
  Future<List<EpisodeModel>?> fetchPublishedEpisodes({
    required String publisherId,
  }) async {
    if (publisherId.isEmpty) return const [];

    // Parent must be readable before listing episodes (Security Rules).
    String podcastName = '';
    try {
      final pod = await _firestore
          .collection(ModerationConstants.podcastsCollection)
          .doc(publisherId)
          .get();
      if (!pod.exists) return const [];
      if (!ModerationConstants.isPubliclyVisible(
        pod.data()?[ModerationConstants.moderationStatusField]?.toString(),
      )) {
        return const [];
      }
      podcastName = (pod.data()?['podcastName'] ?? '').toString().trim();
    } catch (_) {
      return null;
    }

    QuerySnapshot<Map<String, dynamic>> snap;
    try {
      snap = await _episodesCol(
        publisherId,
      ).get(const GetOptions(source: Source.server));
    } catch (_) {
      try {
        snap = await _episodesCol(publisherId).get();
      } catch (_) {
        return null;
      }
    }

    final episodes = <EpisodeModel>[];
    for (final doc in snap.docs) {
      try {
        final data = Map<String, dynamic>.from(doc.data());
        final epStatus = (data[ModerationConstants.moderationStatusField] ?? '')
            .toString();
        if (epStatus == ModerationConstants.moderationRemoved) continue;
        data['uuid'] = doc.id;
        data['userId'] = publisherId;
        if (podcastName.isNotEmpty) data['podcastName'] = podcastName;
        episodes.add(EpisodeModel.fromJson(data));
      } catch (_) {}
    }
    return episodes;
  }

  /// Prefers the 1-doc channel map. Falls back once for legacy per-episode
  /// docs, then backfills the map so the next open is a single read.
  Future<Map<String, Map<String, dynamic>?>> fetchInteractions({
    required String publisherId,
    required String viewerUid,
    required List<String> uuids,
    required bool Function() isCancelled,
  }) async {
    if (uuids.isEmpty) return const {};

    final flagsRef = PublishedFlagsStore.doc(
      _firestore,
      viewerId: viewerUid,
      publisherId: publisherId,
    );

    try {
      final flagsSnap = await flagsRef.get();
      if (isCancelled()) return const {};
      if (flagsSnap.exists) {
        return _fromFlagsDoc(flagsSnap.data(), uuids);
      }
    } catch (_) {
      // Fall through to per-episode reads.
    }

    if (isCancelled()) return const {};
    final legacy = await _fetchLegacyInteractions(
      publisherId: publisherId,
      viewerUid: viewerUid,
      uuids: uuids,
      isCancelled: isCancelled,
    );
    if (isCancelled()) return legacy;

    unawaited(_backfillFlags(flagsRef, legacy));
    return legacy;
  }

  Map<String, Map<String, dynamic>?> _fromFlagsDoc(
    Map<String, dynamic>? data,
    List<String> uuids,
  ) {
    final parsed = PublishedFlagsStore.parseEpisodes(data);
    final result = <String, Map<String, dynamic>?>{};
    for (final uuid in uuids) {
      result[uuid] = parsed[uuid] ?? parsed[PublishedFlagsStore.fieldKey(uuid)];
    }
    return result;
  }

  Future<Map<String, Map<String, dynamic>?>> _fetchLegacyInteractions({
    required String publisherId,
    required String viewerUid,
    required List<String> uuids,
    required bool Function() isCancelled,
  }) async {
    final result = <String, Map<String, dynamic>?>{};
    for (var i = 0; i < uuids.length; i += chunkSize) {
      if (isCancelled()) return result;
      final chunk = uuids.skip(i).take(chunkSize).toList();
      await Future.wait(
        chunk.map((uuid) async {
          try {
            final snap = await _episodeDoc(
              publisherId,
              uuid,
            ).collection('interactions').doc(viewerUid).get();
            result[uuid] = snap.data();
          } catch (_) {
            result[uuid] = null;
          }
        }),
      );
    }
    return result;
  }

  Future<void> _backfillFlags(
    DocumentReference<Map<String, dynamic>> flagsRef,
    Map<String, Map<String, dynamic>?> legacy,
  ) async {
    final patch = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
      'hydrated': true,
    };
    legacy.forEach((uuid, data) {
      if (data == null) return;
      final liked = data['liked'] == true;
      final viewed = data['viewed'] == true;
      final reviewed = data['reviewed'] == true;
      final commented = data['commented'] == true;
      if (!liked && !viewed && !reviewed && !commented) return;
      final prefix =
          '${PublishedFlagsStore.episodesField}.${PublishedFlagsStore.fieldKey(uuid)}';
      patch['$prefix.liked'] = liked;
      patch['$prefix.viewed'] = viewed;
      patch['$prefix.reviewed'] = reviewed;
      patch['$prefix.commented'] = commented;
    });
    try {
      await flagsRef.set(patch, SetOptions(merge: true));
    } catch (_) {}
  }
}
