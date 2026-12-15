/// Pure helpers for listener episode interactions on Firebase Spark.
///
/// **Aggregate counters on `episode.stats` / `podcast.rating_sum|count`:**
/// Firestore Security Rules evaluate each document write independently and
/// `get()` inside a rule sees pre-transaction state. Rules therefore cannot
/// prove that a `FieldValue.increment` on those denormalized fields matches a
/// real `interactions/{uid}` state transition in the same transaction.
/// Opening listener write access to those fields would be a weak permission.
/// Phase A keeps per-user docs (`interactions`, `reviews`, `ratings/{uid}`) as
/// the trusted client-writable source and does not open those aggregate writes.
class EpisodeInteractionPolicy {
  EpisodeInteractionPolicy._();

  static bool shouldApplyCompletion(Map<String, dynamic>? interaction) {
    return interaction?['completed'] != true;
  }

  static bool shouldApplyView(Map<String, dynamic>? interaction) {
    return interaction?['viewed'] != true;
  }

  static bool shouldApplyLike(Map<String, dynamic>? interaction) {
    return interaction?['liked'] != true;
  }

  static bool shouldApplyUnlike(Map<String, dynamic>? interaction) {
    return interaction?['liked'] == true;
  }

  /// First-time review increments comment/review counters; edits do not.
  static bool shouldIncrementReviewCounters(Map<String, dynamic>? interaction) {
    return interaction?['reviewed'] != true;
  }

  static double ratingDelta({
    required double previousRating,
    required double nextRating,
  }) {
    return nextRating - previousRating;
  }

  static int ratingCountDelta({required bool hadRatedBefore}) {
    return hadRatedBefore ? 0 : 1;
  }
}
