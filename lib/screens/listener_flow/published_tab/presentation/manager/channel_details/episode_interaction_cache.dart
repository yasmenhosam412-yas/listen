import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class CachedEpisodeInteraction {
  const CachedEpisodeInteraction({
    required this.isLiked,
    required this.isViewed,
    required this.isReviewed,
    required this.isCommented,
    required this.statsSnapshot,
  });

  final bool isLiked;
  final bool isViewed;
  final bool isReviewed;
  final bool isCommented;

  /// Last optimistic / hydrated counters so reopening the channel does not reset UI.
  final EpisodeStats statsSnapshot;

  static String cacheKey(
    String publisherId,
    String viewerUid,
    String episodeUuid,
  ) => '$publisherId::$viewerUid::$episodeUuid';
}

/// Session-scoped so likes/views survive popping and reopening a channel.
class EpisodeInteractionCache {
  EpisodeInteractionCache();

  static final EpisodeInteractionCache instance = EpisodeInteractionCache();

  static const int _evictAfter = 900;
  static const int _evictBatch = 400;

  final Map<String, CachedEpisodeInteraction> _store = {};

  EpisodeModel apply(EpisodeModel episode, String publisherId, String? uid) {
    if (uid == null) return episode;
    final cached =
        _store[CachedEpisodeInteraction.cacheKey(
          publisherId,
          uid,
          episode.uuid,
        )];
    if (cached == null) return episode;
    return episode.copyWith(
      isLiked: cached.isLiked || episode.isLiked,
      isViewed: cached.isViewed || episode.isViewed,
      isReviewed: cached.isReviewed || episode.isReviewed,
      isCommented: cached.isCommented || episode.isCommented,
      stats: episode.stats.mergePreferHigher(cached.statsSnapshot),
    );
  }

  void write(EpisodeModel episode, String publisherId, String? uid) {
    if (uid == null) return;
    final key = CachedEpisodeInteraction.cacheKey(
      publisherId,
      uid,
      episode.uuid,
    );
    final prev = _store[key];
    _store[key] = CachedEpisodeInteraction(
      isLiked: episode.isLiked || (prev?.isLiked ?? false),
      isViewed: episode.isViewed || (prev?.isViewed ?? false),
      isReviewed: episode.isReviewed || (prev?.isReviewed ?? false),
      isCommented: episode.isCommented || (prev?.isCommented ?? false),
      statsSnapshot: prev != null
          ? episode.stats.mergePreferHigher(prev.statsSnapshot)
          : episode.stats,
    );
    _evictIfNeeded();
  }

  void _evictIfNeeded() {
    if (_store.length <= _evictAfter) return;
    final keys = _store.keys.toList();
    for (var i = 0; i < _evictBatch && i < keys.length; i++) {
      _store.remove(keys[i]);
    }
  }
}
