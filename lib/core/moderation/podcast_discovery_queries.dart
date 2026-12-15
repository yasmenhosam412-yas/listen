import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:liste/core/moderation/moderation_constants.dart';

/// Firestore queries for public podcast discovery that satisfy Security Rules.
///
/// Unbound `podcasts` list queries fail once any channel is `removed` /
/// `under_review`. Legacy channels often omit `moderationStatus` (rules treat
/// missing/empty as public) but are invisible to `== published` equality.
class PodcastDiscoveryQueries {
  PodcastDiscoveryQueries._();

  /// Equality query used when unbound list is denied by Security Rules.
  static Query<Map<String, dynamic>> publishedChannels(
    FirebaseFirestore firestore,
  ) {
    return firestore
        .collection(ModerationConstants.podcastsCollection)
        .where(
          ModerationConstants.moderationStatusField,
          isEqualTo: ModerationConstants.moderationPublished,
        );
  }

  /// Loads channel docs for discovery.
  ///
  /// The podcast list rule allows signed-in users to query the collection.
  /// Non-public channels are removed here so removed / under_review stays out
  /// of the UI. Legacy docs with no moderationStatus stay visible.
  static Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
  loadDiscoverableChannelDocs(
    FirebaseFirestore firestore, {
    GetOptions? options,
  }) async {
    final opts = options ?? const GetOptions();
    final col = firestore.collection(ModerationConstants.podcastsCollection);

    try {
      final all = await col.get(opts);
      return _publicOnly(all.docs);
    } catch (_) {
      try {
        final published = await publishedChannels(firestore).get(opts);
        return published.docs;
      } catch (_) {
        final all = await col.get();
        return _publicOnly(all.docs);
      }
    }
  }

  static List<QueryDocumentSnapshot<Map<String, dynamic>>> _publicOnly(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    return docs
        .where(
          (doc) => ModerationConstants.isPubliclyVisible(
            doc.data()[ModerationConstants.moderationStatusField]?.toString(),
          ),
        )
        .toList();
  }

  /// True for the equality-constrained fallback query only.
  static bool matchesPublishedDiscoveryQuery(String? moderationStatus) {
    return moderationStatus == ModerationConstants.moderationPublished;
  }
}
