import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';

/// Loads per-episode interaction flags and reviews for a published channel.
class ChannelEpisodeHydrator {
  ChannelEpisodeHydrator({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const int maxInteractionUuidsPerPass = 48;
  static const int maxReviewUuidsPerPass = 36;
  static const int chunkSize = 8;
  static const int maxReviewsPerEpisode = 60;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _episodeDoc(
    String publisherId,
    String uuid,
  ) {
    return _firestore
        .collection('podcasts')
        .doc(publisherId)
        .collection('episodes_published')
        .doc(uuid);
  }

  Future<Map<String, Map<String, dynamic>?>> fetchInteractions({
    required String publisherId,
    required String viewerUid,
    required List<String> uuids,
    required bool Function() isCancelled,
  }) async {
    final result = <String, Map<String, dynamic>?>{};
    await _forEachChunk(
      uuids,
      isCancelled: isCancelled,
      fetchOne: (uuid) async {
        try {
          final snap = await _episodeDoc(
            publisherId,
            uuid,
          ).collection('interactions').doc(viewerUid).get();
          result[uuid] = snap.data();
        } catch (_) {
          result[uuid] = null;
        }
      },
    );
    return result;
  }

  Future<Map<String, List<ReviewModel>>> fetchReviews({
    required String publisherId,
    required List<String> uuids,
    required bool Function() isCancelled,
  }) async {
    final result = <String, List<ReviewModel>>{};
    await _forEachChunk(
      uuids,
      isCancelled: isCancelled,
      fetchOne: (uuid) async {
        try {
          final snap = await _episodeDoc(
            publisherId,
            uuid,
          ).collection('reviews').limit(maxReviewsPerEpisode).get();
          result[uuid] = snap.docs
              .map((d) => ReviewModel.fromMap(d.data()))
              .toList();
        } catch (_) {
          result[uuid] = const <ReviewModel>[];
        }
      },
    );
    return result;
  }

  Future<void> _forEachChunk(
    List<String> uuids, {
    required bool Function() isCancelled,
    required Future<void> Function(String uuid) fetchOne,
  }) async {
    for (var i = 0; i < uuids.length; i += chunkSize) {
      if (isCancelled()) return;
      final chunk = uuids.skip(i).take(chunkSize).toList();
      await Future.wait(chunk.map(fetchOne));
    }
  }
}
