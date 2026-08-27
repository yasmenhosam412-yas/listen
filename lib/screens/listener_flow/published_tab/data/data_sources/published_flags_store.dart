import 'package:cloud_firestore/cloud_firestore.dart';

/// One Firestore document per listener+channel with every episode flag.
///
/// Path: `users/{viewerId}/published_flags/{publisherId}`
///
/// Opening a channel is 1 read instead of 1 get per episode. Writes still go
/// to `episodes_published/{id}/interactions/{uid}` for uniqueness, and this
/// map is updated in the same transaction so the next open stays cheap.
class PublishedFlagsStore {
  PublishedFlagsStore._();

  static const String collection = 'published_flags';
  static const String episodesField = 'episodes';

  static DocumentReference<Map<String, dynamic>> doc(
    FirebaseFirestore firestore, {
    required String viewerId,
    required String publisherId,
  }) {
    return firestore
        .collection('users')
        .doc(viewerId)
        .collection(collection)
        .doc(publisherId);
  }

  /// Nested-field merge so one episode update does not wipe the rest.
  static Map<String, dynamic> episodePatch({
    required String episodeUuid,
    bool? liked,
    bool? viewed,
    bool? reviewed,
    bool? commented,
  }) {
    final key = fieldKey(episodeUuid);
    final prefix = '$episodesField.$key';
    final patch = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (liked != null) patch['$prefix.liked'] = liked;
    if (viewed != null) patch['$prefix.viewed'] = viewed;
    if (reviewed != null) patch['$prefix.reviewed'] = reviewed;
    if (commented != null) patch['$prefix.commented'] = commented;
    return patch;
  }

  static Map<String, Map<String, dynamic>> parseEpisodes(
    Map<String, dynamic>? data,
  ) {
    final raw = data?[episodesField];
    if (raw is! Map) return const {};
    final result = <String, Map<String, dynamic>>{};
    raw.forEach((key, value) {
      if (value is Map) {
        result[key.toString()] = Map<String, dynamic>.from(value);
      }
    });
    return result;
  }

  /// Dots/slashes would break dotted field-path updates.
  static String fieldKey(String uuid) {
    return uuid.replaceAll('.', '_').replaceAll('/', '_');
  }
}
