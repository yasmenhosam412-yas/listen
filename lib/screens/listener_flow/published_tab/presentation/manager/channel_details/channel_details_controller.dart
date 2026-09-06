import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/channel_episode_hydrator.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/channel_details/channel_episode_mutations.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/channel_details/channel_rss_pager.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/channel_details/episode_interaction_cache.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';

class ChannelDetailsController extends ChangeNotifier {
  ChannelDetailsController({
    required this.series,
    required this.fallbackUserId,
    ChannelEpisodeHydrator? hydrator,
    EpisodeInteractionCache? interactionCache,
    ChannelRssPager? rssPager,
  }) : _hydrator = hydrator ?? ChannelEpisodeHydrator(),
       _cache = interactionCache ?? EpisodeInteractionCache.instance,
       _rss = rssPager ?? ChannelRssPager();

  final PodcastSeriesModel series;
  final String fallbackUserId;
  final ChannelEpisodeHydrator _hydrator;
  final EpisodeInteractionCache _cache;
  final ChannelRssPager _rss;

  List<EpisodeModel> _episodes = [];
  int _publishedEpisodeCount = 0;
  bool _isLoadingRss = false;
  bool _rssStarted = false;
  Timer? _hydrateDebounce;
  Timer? _rssLoadTimeout;
  bool _rssFetchCancelled = false;
  int _hydrateGeneration = 0;
  bool _disposed = false;

  List<EpisodeModel> get episodes => _episodes;
  bool get isLoadingRss => _isLoadingRss;
  bool get showRssPlaceholder => _isLoadingRss && _rss.buffer.isEmpty;
  int get episodeCount {
    final ids = <String>{};
    for (final episode in _episodes) {
      if (episode.isListableEpisode) ids.add(episode.uuid);
    }
    for (final episode in _rss.buffer) {
      if (episode.isListableEpisode) ids.add(episode.uuid);
    }
    return ids.length;
  }

  String get publisherId {
    final userId = series.userId;
    if (userId != null && userId.isNotEmpty) return userId;
    return fallbackUserId;
  }

  String? get _viewerUid => FirebaseAuth.instance.currentUser?.uid;

  void start() {
    final published = <EpisodeModel>[];
    final rssItems = <EpisodeModel>[];
    for (final episode in series.episodes) {
      if (episode.isRssPlaceholder) continue;
      if (!episode.isListableEpisode) continue;
      if (episode.isRssFeedEpisode) {
        rssItems.add(_decorate(episode));
      } else {
        published.add(_decorate(episode));
      }
    }
    _episodes = [...published, ...rssItems];
    _publishedEpisodeCount = published.length;
    _rss.seedFromSeries(published);
    for (final episode in rssItems) {
      _rss.knownUuids.add(episode.uuid);
      final mediaId = ChannelRssPager.stableIdFromMediaUrl(episode.mediaUrl);
      if (mediaId.isNotEmpty) _rss.knownUuids.add(mediaId);
      _rss.buffer.add(episode);
    }
    _beginRssIfNeeded(series.episodes);
  }

  Future<void> hydrateAll() async {
    await _reloadPublishedEpisodes();
    unawaited(_hydrateInteractionFlags());
  }

  Future<void> _reloadPublishedEpisodes() async {
    final fetched = await _hydrator.fetchPublishedEpisodes(
      publisherId: publisherId,
    );
    if (_disposed || fetched == null) return;

    final published = fetched
        .where((e) => e.isListableEpisode)
        .map(_decorate)
        .toList();
    final publishedIds = {for (final episode in published) episode.uuid};
    final rssItems = [
      for (final episode in _episodes)
        if (!publishedIds.contains(episode.uuid) && episode.isListableEpisode)
          episode,
    ];

    _episodes = [...published, ...rssItems];
    _publishedEpisodeCount = published.length;
    _rss.seedFromSeries(published);
    _notify();
    _beginRssIfNeeded(fetched);
  }

  void loadMoreFromBuffer() {
    final rssShown = _episodes.length - _publishedEpisodeCount;
    if (rssShown >= _rss.buffer.length && !_isLoadingRss) return;

    final nextItems = _rss.nextPage(
      visibleCount: _episodes.length,
      publishedCount: _publishedEpisodeCount,
      decorate: _decorate,
    );
    final newUuids = nextItems.map((e) => e.uuid).toSet();
    if (nextItems.isNotEmpty) {
      _episodes = [..._episodes, ...nextItems];
      _notify();
    }
    _scheduleHydrateInteractionFlags(onlyUuids: newUuids);
  }

  void patchEpisode(
    String uuid,
    EpisodeModel Function(EpisodeModel episode) transform,
  ) {
    _episodes = _mapUuid(_episodes, uuid, transform);
    _replaceRssBuffer(_mapUuid(_rss.buffer, uuid, transform));
    final updated = episodeByUuid(uuid);
    if (updated != null) {
      _cache.write(updated, publisherId, _viewerUid);
    }
    _notify();
  }

  void toggleLike(EpisodeModel episode) {
    patchEpisode(episode.uuid, withLikeToggled);
  }

  void markViewed(EpisodeModel episode) {
    patchEpisode(episode.uuid, withViewed);
  }

  void applyComment(String uuid, ReviewModel result) {
    patchEpisode(uuid, (episode) => withCommentResult(episode, result));
  }

  EpisodeModel? episodeByUuid(String uuid) {
    for (final episode in _episodes) {
      if (episode.uuid == uuid) return episode;
    }
    return null;
  }

  bool canStartPlayback(EpisodeModel episode) {
    final url = episode.mediaUrl.trim();
    if (episode.contentType == ContentType.youtube ||
        episode.contentType == ContentType.video) {
      return url.isNotEmpty;
    }
    return episode.hasPlayableMedia;
  }

  List<EpisodeModel> playbackQueue(EpisodeModel selected) {
    final playable = _episodes.where(canStartPlayback).toList();
    if (playable.isEmpty) {
      return canStartPlayback(selected) ? [selected] : const [];
    }
    final index = playable.indexWhere((e) => e.uuid == selected.uuid);
    if (index <= 0) return playable;
    return [...playable.sublist(index), ...playable.sublist(0, index)];
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _hydrateDebounce?.cancel();
    _rssLoadTimeout?.cancel();
    _hydrateGeneration++;
    _rssFetchCancelled = true;
    super.dispose();
  }

  EpisodeModel _decorate(EpisodeModel episode) {
    return _cache.apply(episode, publisherId, _viewerUid);
  }

  void _beginRssIfNeeded(List<EpisodeModel> pool) {
    if (_rssStarted) return;
    final rssPlaceholders = pool.where((e) => e.isRssPlaceholder).toList();
    if (rssPlaceholders.isEmpty) return;
    final rssPlaceholder = rssPlaceholders.first;
    if (rssPlaceholder.mediaUrl.isEmpty) return;

    _rssStarted = true;
    _isLoadingRss = true;
    _rssFetchCancelled = false;
    _rssLoadTimeout?.cancel();
    _rssLoadTimeout = Timer(const Duration(seconds: 25), () {
      if (_disposed) return;
      _rssFetchCancelled = true;
      _finishRssLoading();
    });
    unawaited(_loadRssEpisodes(rssPlaceholder.mediaUrl));
  }

  Future<void> _loadRssEpisodes(String feedUrl) async {
    try {
      final parsed = await _rss.fetchFeed(feedUrl, fallbackUserId);
      if (_rssFetchCancelled) return;
      final toAppend = _rss.ingestParsed(
        parsed: parsed,
        visibleCount: _episodes.length,
        publishedCount: _publishedEpisodeCount,
        decorate: _decorate,
      );
      if (toAppend.isNotEmpty) {
        _episodes = [..._episodes, ...toAppend];
        _notify();
      }
    } catch (_) {
      // Feed errors are non-fatal; screen still shows published episodes.
    } finally {
      if (!_rssFetchCancelled) {
        _finishRssLoading();
      }
    }
  }

  void _finishRssLoading() {
    _rssLoadTimeout?.cancel();
    _rssLoadTimeout = null;
    if (_isLoadingRss) {
      _isLoadingRss = false;
      _notify();
    }
    if (!_disposed) unawaited(_hydrateInteractionFlags());
  }

  void _scheduleHydrateInteractionFlags({Set<String>? onlyUuids}) {
    _hydrateDebounce?.cancel();
    _hydrateDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!_disposed) {
        unawaited(_hydrateInteractionFlags(onlyUuids: onlyUuids));
      }
    });
  }

  Future<void> _hydrateInteractionFlags({Set<String>? onlyUuids}) async {
    final uid = _viewerUid;
    if (uid == null || _disposed) return;

    final gen = ++_hydrateGeneration;
    final uuids = _uuidsForPass(
      onlyUuids,
      ChannelEpisodeHydrator.maxInteractionUuidsPerPass,
    );
    if (uuids.isEmpty) return;

    final interactionByUuid = await _hydrator.fetchInteractions(
      publisherId: publisherId,
      viewerUid: uid,
      uuids: uuids,
      isCancelled: () => gen != _hydrateGeneration,
    );
    if (_disposed || gen != _hydrateGeneration) return;

    EpisodeModel mergeFlags(EpisodeModel episode) {
      if (!interactionByUuid.containsKey(episode.uuid)) return episode;
      final data = interactionByUuid[episode.uuid];
      if (data == null) return episode;
      return episode.copyWith(
        isLiked: data.containsKey('liked')
            ? data['liked'] == true
            : episode.isLiked,
        isViewed: data['viewed'] == true || episode.isViewed,
        isReviewed: data['reviewed'] == true || episode.isReviewed,
        isCommented: data['commented'] == true || episode.isCommented,
      );
    }

    _episodes = _episodes.map(mergeFlags).toList();
    _replaceRssBuffer(_rss.buffer.map(mergeFlags).toList());
    _notify();
    for (final episode in _episodes) {
      if (interactionByUuid[episode.uuid] != null) {
        _cache.write(episode, publisherId, uid);
      }
    }
  }

  List<String> _uuidsForPass(Set<String>? onlyUuids, int max) {
    if (onlyUuids != null && onlyUuids.isNotEmpty) {
      return onlyUuids.take(max).toList();
    }
    return _episodes.map((e) => e.uuid).take(max).toList();
  }

  void _replaceRssBuffer(List<EpisodeModel> next) {
    _rss.buffer
      ..clear()
      ..addAll(next);
  }

  List<EpisodeModel> _mapUuid(
    List<EpisodeModel> list,
    String uuid,
    EpisodeModel Function(EpisodeModel episode) transform,
  ) {
    return [
      for (final episode in list)
        if (episode.uuid == uuid) transform(episode) else episode,
    ];
  }
}
