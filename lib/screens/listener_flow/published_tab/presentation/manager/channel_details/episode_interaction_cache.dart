import 'dart:async';

import 'package:hive/hive.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class CachedEpisodeInteraction {
  const CachedEpisodeInteraction({
    required this.isLiked,
    required this.isViewed,
    required this.isReviewed,
    required this.isCommented,
    required this.statsSnapshot,
    this.updatedAtMs = 0,
  });

  final bool isLiked;
  final bool isViewed;
  final bool isReviewed;
  final bool isCommented;

  /// Last optimistic / hydrated counters so reopening the channel does not reset UI.
  final EpisodeStats statsSnapshot;
  final int updatedAtMs;

  static String cacheKey(
    String publisherId,
    String viewerUid,
    String episodeUuid,
  ) => '$publisherId::$viewerUid::$episodeUuid';

  Map<String, dynamic> toMap() => {
    'l': isLiked,
    'v': isViewed,
    'r': isReviewed,
    'c': isCommented,
    's': statsSnapshot.toJson(),
    't': updatedAtMs,
  };

  factory CachedEpisodeInteraction.fromMap(Map<dynamic, dynamic> map) {
    final statsRaw = map['s'];
    return CachedEpisodeInteraction(
      isLiked: map['l'] == true,
      isViewed: map['v'] == true,
      isReviewed: map['r'] == true,
      isCommented: map['c'] == true,
      statsSnapshot: statsRaw is Map
          ? EpisodeStats.fromJson(Map<String, dynamic>.from(statsRaw))
          : const EpisodeStats(),
      updatedAtMs: (map['t'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Memory + Hive so likes/views survive popping a channel and cold starts.
class EpisodeInteractionCache {
  EpisodeInteractionCache();

  static final EpisodeInteractionCache instance = EpisodeInteractionCache();

  static const String boxName = 'published_episode_flags';
  static const int _evictAfter = 900;
  static const int _evictBatch = 400;
  static const int _hiveMaxEntries = 1500;

  final Map<String, CachedEpisodeInteraction> _store = {};
  final Set<String> _dirty = {};
  Box? _box;
  Timer? _persistDebounce;
  bool _loaded = false;

  Future<void> attachBox(Box box) async {
    _box = box;
    _loadFromBox();
    await _pruneHiveIfNeeded();
  }

  Future<void> clear() async {
    _persistDebounce?.cancel();
    _dirty.clear();
    _store.clear();
    try {
      await _box?.clear();
    } catch (_) {}
  }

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
      isLiked: cached.isLiked,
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
      isLiked: episode.isLiked,
      isViewed: episode.isViewed || (prev?.isViewed ?? false),
      isReviewed: episode.isReviewed || (prev?.isReviewed ?? false),
      isCommented: episode.isCommented || (prev?.isCommented ?? false),
      statsSnapshot: prev != null
          ? episode.stats.mergePreferHigher(prev.statsSnapshot)
          : episode.stats,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    _dirty.add(key);
    _evictIfNeeded();
    _schedulePersist();
  }

  void _loadFromBox() {
    if (_loaded) return;
    final box = _box;
    if (box == null) return;
    _loaded = true;
    for (final key in box.keys) {
      final raw = box.get(key);
      if (key is! String || raw is! Map) continue;
      _store[key] = CachedEpisodeInteraction.fromMap(raw);
    }
  }

  void _schedulePersist() {
    _persistDebounce?.cancel();
    _persistDebounce = Timer(const Duration(milliseconds: 280), () {
      unawaited(_flushDirty());
    });
  }

  Future<void> _flushDirty() async {
    final box = _box;
    if (box == null || _dirty.isEmpty) return;
    final keys = List<String>.from(_dirty);
    _dirty.clear();
    final payload = <String, Map<String, dynamic>>{};
    for (final key in keys) {
      final cached = _store[key];
      if (cached != null) payload[key] = cached.toMap();
    }
    if (payload.isNotEmpty) await box.putAll(payload);
  }

  void _evictIfNeeded() {
    if (_store.length <= _evictAfter) return;
    final keys = _store.keys.toList();
    for (var i = 0; i < _evictBatch && i < keys.length; i++) {
      final key = keys[i];
      _store.remove(key);
      unawaited(_box?.delete(key) ?? Future<void>.value());
    }
  }

  Future<void> _pruneHiveIfNeeded() async {
    final box = _box;
    if (box == null || box.length <= _hiveMaxEntries) return;
    final entries = <(String, int)>[];
    for (final key in box.keys) {
      if (key is! String) continue;
      final raw = box.get(key);
      final ts = raw is Map ? (raw['t'] as num?)?.toInt() ?? 0 : 0;
      entries.add((key, ts));
    }
    entries.sort((a, b) => a.$2.compareTo(b.$2));
    final removeCount = box.length - _hiveMaxEntries + _evictBatch;
    for (var i = 0; i < removeCount && i < entries.length; i++) {
      await box.delete(entries[i].$1);
      _store.remove(entries[i].$1);
    }
  }
}
