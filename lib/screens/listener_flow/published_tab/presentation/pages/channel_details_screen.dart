import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:crypto/crypto.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/comments_bottom_sheet.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';
import '../../../../../core/utils/enums.dart';
import '../widgets/channel_info.dart';
import '../widgets/episode_item.dart';

class _CachedEpisodeInteraction {
  const _CachedEpisodeInteraction({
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

  static String cacheKey(String publisherId, String viewerUid, String episodeUuid) =>
      '$publisherId::$viewerUid::$episodeUuid';
}

EpisodeStats _mergeStatsPreferHigher(EpisodeStats a, EpisodeStats b) {
  return EpisodeStats(
    likesCount: math.max(a.likesCount, b.likesCount),
    commentsCount: math.max(a.commentsCount, b.commentsCount),
    reviewsCount: math.max(a.reviewsCount, b.reviewsCount),
    sharesCount: math.max(a.sharesCount, b.sharesCount),
    listenersCount: math.max(a.listenersCount, b.listenersCount),
  );
}

final Map<String, _CachedEpisodeInteraction> _publishedChannelInteractionCache = {};

class ChannelDetailsScreen extends StatefulWidget {
  final PodcastSeriesModel series;
  final Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  )
  onSelectNew;
  final String userId;

  const ChannelDetailsScreen({
    super.key,
    required this.series,
    required this.onSelectNew,
    required this.userId,
  });

  @override
  State<ChannelDetailsScreen> createState() => _ChannelDetailsScreenState();
}

class _ChannelDetailsScreenState extends State<ChannelDetailsScreen> {
  List<EpisodeModel> _allEpisodes = [];
  List<EpisodeModel> _rssStreamBuffer = [];
  Timer? _hydrateDebounce;
  Timer? _rssLoadTimeout;
  bool _rssFetchCancelled = false;

  /// Max RSS `<item>` rows to parse for this screen (full XML is still downloaded once).
  static const int _rssChannelFetchLimit = 100;

  /// Episodes already present on the channel (published). RSS rows skip these so
  /// the same file is not listed twice. Uses Firestore [uuid] plus the same
  /// `md5(mediaUrl)` id [RssParser] uses, since published docs may not store that uuid.
  final Set<String> _knownRssEpisodeUuids = {};

  bool _isLoadingRss = false;
  final int _pageSize = 20;
  /// Non-RSS episodes shown at the top; RSS buffer paging skips this many items.
  int _publishedEpisodeCount = 0;
  final ScrollController _scrollController = ScrollController();
  int _hydrateGeneration = 0;
  int _reviewHydrateGeneration = 0;

  /// Avoid double-taps starting duplicate loads / double pops.
  bool _playTransitionInFlight = false;

  static const int _maxHydrateUuidsPerPass = 48;
  static const int _hydrateChunkSize = 8;
  static const int _maxReviewHydrateUuidsPerPass = 36;
  static const int _maxReviewsPerEpisode = 60;

  @override
  void initState() {
    super.initState();
    _allEpisodes = widget.series.episodes
        .where((e) => e.contentType != ContentType.rss)
        .map(_applyInteractionCacheToEpisode)
        .toList();
    _publishedEpisodeCount = _allEpisodes.length;
    _seedRssDedupeFromSeries();
    _scrollController.addListener(_onScroll);
    _initRssStream();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_hydrateInteractionFlags());
        unawaited(_hydrateReviews());
      }
    });
  }

  EpisodeModel _applyInteractionCacheToEpisode(EpisodeModel e) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return e;
    final cached = _publishedChannelInteractionCache[
        _CachedEpisodeInteraction.cacheKey(_publisherId, uid, e.uuid)];
    if (cached == null) return e;
    return e.copyWith(
      isLiked: cached.isLiked || e.isLiked,
      isViewed: cached.isViewed || e.isViewed,
      isReviewed: cached.isReviewed || e.isReviewed,
      isCommented: cached.isCommented || e.isCommented,
      stats: _mergeStatsPreferHigher(e.stats, cached.statsSnapshot),
    );
  }

  void _writeInteractionCacheFromEpisode(EpisodeModel e) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final key = _CachedEpisodeInteraction.cacheKey(_publisherId, uid, e.uuid);
    final prev = _publishedChannelInteractionCache[key];
    _publishedChannelInteractionCache[key] = _CachedEpisodeInteraction(
      isLiked: e.isLiked || (prev?.isLiked ?? false),
      isViewed: e.isViewed || (prev?.isViewed ?? false),
      isReviewed: e.isReviewed || (prev?.isReviewed ?? false),
      isCommented: e.isCommented || (prev?.isCommented ?? false),
      statsSnapshot: prev != null
          ? _mergeStatsPreferHigher(e.stats, prev.statsSnapshot)
          : e.stats,
    );
    if (_publishedChannelInteractionCache.length > 900) {
      final keys = _publishedChannelInteractionCache.keys.toList();
      for (var i = 0; i < 400 && i < keys.length; i++) {
        _publishedChannelInteractionCache.remove(keys[i]);
      }
    }
  }

  void _scheduleHydrateInteractionFlags({Set<String>? onlyUuids}) {
    _hydrateDebounce?.cancel();
    _hydrateDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        unawaited(_hydrateInteractionFlags(onlyUuids: onlyUuids));
      }
    });
  }

  Future<void> _hydrateInteractionFlags({Set<String>? onlyUuids}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || !mounted) return;

    final gen = ++_hydrateGeneration;
    final pub = _publisherId;

    final List<String> uuids;
    if (onlyUuids != null && onlyUuids.isNotEmpty) {
      uuids = onlyUuids.take(_maxHydrateUuidsPerPass).toList();
    } else {
      uuids = _allEpisodes
          .map((e) => e.uuid)
          .take(_maxHydrateUuidsPerPass)
          .toList();
    }
    if (uuids.isEmpty) return;

    final interactionByUuid = <String, Map<String, dynamic>?>{};

    for (var i = 0; i < uuids.length; i += _hydrateChunkSize) {
      if (!mounted || gen != _hydrateGeneration) return;
      final chunk = uuids.skip(i).take(_hydrateChunkSize).toList();
      await Future.wait(
        chunk.map((uuid) async {
          try {
            final snap = await FirebaseFirestore.instance
                .collection("podcasts")
                .doc(pub)
                .collection("episodes_published")
                .doc(uuid)
                .collection("interactions")
                .doc(uid)
                .get();
            interactionByUuid[uuid] = snap.data();
          } catch (_) {
            interactionByUuid[uuid] = null;
          }
        }),
      );
    }

    if (!mounted || gen != _hydrateGeneration) return;

    EpisodeModel mergeFlags(EpisodeModel e) {
      if (!interactionByUuid.containsKey(e.uuid)) return e;
      final d = interactionByUuid[e.uuid];
      if (d == null) return e;
      return e.copyWith(
        isLiked: d["liked"] == true || e.isLiked,
        isViewed: d["viewed"] == true || e.isViewed,
        isReviewed: d["reviewed"] == true || e.isReviewed,
        isCommented: d["commented"] == true || e.isCommented,
      );
    }

    final mergedMain = _allEpisodes.map(mergeFlags).toList();
    final mergedRss = _rssStreamBuffer.map(mergeFlags).toList();
    setState(() {
      _allEpisodes = mergedMain;
      _rssStreamBuffer = mergedRss;
    });
    for (final e in mergedMain) {
      final raw = interactionByUuid[e.uuid];
      if (raw != null) {
        _writeInteractionCacheFromEpisode(e);
      }
    }
  }

  Future<void> _hydrateReviews({Set<String>? onlyUuids}) async {
    if (!mounted) return;
    final gen = ++_reviewHydrateGeneration;
    final pub = _publisherId;

    final List<String> uuids;
    if (onlyUuids != null && onlyUuids.isNotEmpty) {
      uuids = onlyUuids.take(_maxReviewHydrateUuidsPerPass).toList();
    } else {
      uuids = _allEpisodes
          .map((e) => e.uuid)
          .take(_maxReviewHydrateUuidsPerPass)
          .toList();
    }
    if (uuids.isEmpty) return;

    final reviewsByUuid = <String, List<ReviewModel>>{};

    for (var i = 0; i < uuids.length; i += _hydrateChunkSize) {
      if (!mounted || gen != _reviewHydrateGeneration) return;
      final chunk = uuids.skip(i).take(_hydrateChunkSize).toList();
      await Future.wait(
        chunk.map((uuid) async {
          try {
            final snap = await FirebaseFirestore.instance
                .collection("podcasts")
                .doc(pub)
                .collection("episodes_published")
                .doc(uuid)
                .collection("reviews")
                .limit(_maxReviewsPerEpisode)
                .get();
            reviewsByUuid[uuid] = snap.docs
                .map((d) => ReviewModel.fromMap(d.data()))
                .toList();
          } catch (_) {
            reviewsByUuid[uuid] = const <ReviewModel>[];
          }
        }),
      );
    }

    if (!mounted || gen != _reviewHydrateGeneration) return;

    EpisodeModel mergeReviews(EpisodeModel e) {
      if (!reviewsByUuid.containsKey(e.uuid)) return e;
      final fromServer = reviewsByUuid[e.uuid] ?? const <ReviewModel>[];
      return e.copyWith(reviews: fromServer);
    }

    setState(() {
      _allEpisodes = _allEpisodes.map(mergeReviews).toList();
      _rssStreamBuffer = _rssStreamBuffer.map(mergeReviews).toList();
    });
  }

  static String _stableRssIdFromMediaUrl(String mediaUrl) {
    final t = mediaUrl.trim();
    if (t.isEmpty) return '';
    return md5.convert(utf8.encode(t)).toString();
  }

  void _seedRssDedupeFromSeries() {
    for (final e in widget.series.episodes) {
      _knownRssEpisodeUuids.add(e.uuid);
      if (e.contentType == ContentType.rss) {
        continue;
      }
      final fromMedia = _stableRssIdFromMediaUrl(e.mediaUrl);
      if (fromMedia.isNotEmpty) {
        _knownRssEpisodeUuids.add(fromMedia);
      }
    }
  }

  bool _isAlreadyKnownRssEpisode(EpisodeModel episode) {
    return _knownRssEpisodeUuids.contains(episode.uuid);
  }

  void _registerRssEpisodeAsKnown(EpisodeModel episode) {
    _knownRssEpisodeUuids.add(episode.uuid);
  }

  void _finishRssLoading() {
    _rssLoadTimeout?.cancel();
    _rssLoadTimeout = null;
    if (!mounted) return;
    if (_isLoadingRss) {
      setState(() => _isLoadingRss = false);
    }
    unawaited(_hydrateInteractionFlags());
    unawaited(_hydrateReviews());
  }

  void _initRssStream() {
    final rssPlaceholders = widget.series.episodes
        .where((e) => e.contentType == ContentType.rss)
        .toList();
    if (rssPlaceholders.isEmpty) {
      return;
    }

    final rssPlaceholder = rssPlaceholders.first;
    if (rssPlaceholder.mediaUrl.isEmpty) {
      return;
    }

    setState(() => _isLoadingRss = true);

    _rssFetchCancelled = false;
    _rssLoadTimeout?.cancel();
    _rssLoadTimeout = Timer(const Duration(seconds: 25), () {
      if (!mounted) return;
      _rssFetchCancelled = true;
      _finishRssLoading();
    });

    unawaited(_loadRssEpisodesForChannel(rssPlaceholder.mediaUrl));
  }

  Future<void> _loadRssEpisodesForChannel(String feedUrl) async {
    try {
      final episodes = await RssParser.parseRss(
        feedUrl,
        userId: widget.userId,
        limit: _rssChannelFetchLimit,
      );
      if (!mounted || _rssFetchCancelled) return;

      final toAppendMain = <EpisodeModel>[];
      var virtualMainLen = _allEpisodes.length;
      for (final episode in episodes) {
        if (_isAlreadyKnownRssEpisode(episode)) continue;
        _registerRssEpisodeAsKnown(episode);
        _rssStreamBuffer.add(episode);
        final rssShown = virtualMainLen - _publishedEpisodeCount;
        if (rssShown < _pageSize) {
          toAppendMain.add(_applyInteractionCacheToEpisode(episode));
          virtualMainLen++;
        }
      }
      if (toAppendMain.isNotEmpty) {
        setState(() {
          _allEpisodes.addAll(toAppendMain);
        });
      }
    } catch (_) {
      // Feed errors are non-fatal; screen still shows published episodes.
    } finally {
      if (mounted && !_rssFetchCancelled) {
        _finishRssLoading();
      }
    }
  }

  void _loadMoreFromBuffer() {
    final rssShown = _allEpisodes.length - _publishedEpisodeCount;
    if (rssShown >= _rssStreamBuffer.length && !_isLoadingRss) {
      return;
    }

    final nextItems = _rssStreamBuffer
        .skip(rssShown)
        .take(_pageSize)
        .toList();
    final newUuids = nextItems.map((e) => e.uuid).toSet();
    final hydrated = nextItems.map(_applyInteractionCacheToEpisode).toList();

    setState(() {
      _allEpisodes.addAll(hydrated);
    });
    _scheduleHydrateInteractionFlags(onlyUuids: newUuids);
    unawaited(_hydrateReviews(onlyUuids: newUuids));
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 400) {
      _loadMoreFromBuffer();
    }
  }

  @override
  void dispose() {
    _hydrateDebounce?.cancel();
    _rssLoadTimeout?.cancel();
    _hydrateGeneration++;
    _reviewHydrateGeneration++;
    _rssFetchCancelled = true;
    _scrollController.dispose();
    super.dispose();
  }

  String get _publisherId {
    final u = widget.series.userId;
    if (u != null && u.isNotEmpty) return u;
    return widget.userId;
  }

  void _patchEpisode(String uuid, EpisodeModel Function(EpisodeModel e) transform) {
    setState(() {
      _allEpisodes = [
        for (final e in _allEpisodes)
          if (e.uuid == uuid) transform(e) else e,
      ];
      _rssStreamBuffer = [
        for (final e in _rssStreamBuffer)
          if (e.uuid == uuid) transform(e) else e,
      ];
    });
    final updated = _episodeByUuid(uuid);
    if (updated != null) {
      _writeInteractionCacheFromEpisode(updated);
    }
  }

  EpisodeModel? _episodeByUuid(String uuid) {
    for (final e in _allEpisodes) {
      if (e.uuid == uuid) return e;
    }
    return null;
  }

  bool _episodeCanStartPlayback(EpisodeModel e) {
    final url = e.mediaUrl.trim();
    if (e.contentType == ContentType.youtube ||
        e.contentType == ContentType.video) {
      return url.isNotEmpty;
    }
    return e.hasPlayableMedia;
  }

  /// Playable episodes only, rotated so [selected] is first when present.
  List<EpisodeModel> _playbackQueue(EpisodeModel selected) {
    final playable =
        _allEpisodes.where((e) => _episodeCanStartPlayback(e)).toList();
    if (playable.isEmpty) {
      return _episodeCanStartPlayback(selected) ? [selected] : const [];
    }
    final i = playable.indexWhere((e) => e.uuid == selected.uuid);
    if (i <= 0) return playable;
    return [...playable.sublist(i), ...playable.sublist(0, i)];
  }

  void _endPlayTransitionSoon() {
    Future<void>.delayed(const Duration(milliseconds: 320), () {
      if (mounted) _playTransitionInFlight = false;
    });
  }

  void _onEpisodeLike(EpisodeModel ep) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final username =
        context.read<ProfileBloc>().state.userModel?.username ?? "User";
    if (ep.isLiked) {
      _patchEpisode(
        ep.uuid,
        (e) => e.copyWith(
          isLiked: false,
          stats: e.stats.copyWith(
            likesCount: math.max(0, e.stats.likesCount - 1),
          ),
        ),
      );
      context.read<PublishBloc>().add(
        StaticsEvent(
          userId: _publisherId,
          uuid: ep.uuid,
          field: "unlike",
          username: username,
          userID: uid,
          episode: ep,
        ),
      );
      Toasts.displayToast(AppTexts.likeRemoved);
    } else {
      _patchEpisode(
        ep.uuid,
        (e) => e.copyWith(
          isLiked: true,
          stats: e.stats.copyWith(likesCount: e.stats.likesCount + 1),
        ),
      );
      context.read<PublishBloc>().add(
        StaticsEvent(
          userId: _publisherId,
          uuid: ep.uuid,
          field: "like",
          username: username,
          userID: uid,
          episode: ep,
        ),
      );
      Toasts.displayToast(AppTexts.likeSent);
    }
  }

  Future<void> _onEpisodeComment(EpisodeModel ep) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final result = await showModalBottomSheet<ReviewModel?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CommentsBottomSheet(
        uuid: ep.uuid,
        userId: _publisherId,
        reviews: ep.reviews ?? const <ReviewModel>[],
        episode: ep,
        responderName: widget.series.name,
      ),
    );
    if (!mounted || result == null) return;

    _patchEpisode(ep.uuid, (e) {
      final prev = e.reviews ?? <ReviewModel>[];
      final hadSameUserReview = prev.any((r) => r.userId == result.userId);
      final previousMine = prev.cast<ReviewModel?>().firstWhere(
        (r) => r?.userId == result.userId,
        orElse: () => null,
      );
      final resultWithReply = ReviewModel(
        userId: result.userId,
        username: result.username,
        rating: result.rating,
        comment: result.comment,
        talkerReply: previousMine?.talkerReply ?? result.talkerReply,
        replyAtMs: previousMine?.replyAtMs ?? result.replyAtMs,
      );
      final withoutMine = prev.where((r) => r.userId != result.userId).toList();
      final merged = [...withoutMine, resultWithReply];
      return e.copyWith(
        isReviewed: true,
        isCommented: true,
        reviews: merged,
        stats: e.stats.copyWith(
          commentsCount:
              hadSameUserReview ? e.stats.commentsCount : e.stats.commentsCount + 1,
          reviewsCount:
              hadSameUserReview ? e.stats.reviewsCount : e.stats.reviewsCount + 1,
        ),
      );
    });
  }

  void _onEpisodeSelected(EpisodeModel episode) {
    if (_playTransitionInFlight) return;

    if (!_episodeCanStartPlayback(episode)) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!episode.isViewed) {
      if (uid != null) {
        context.read<PublishBloc>().add(
          StaticsEvent(
            userId: _publisherId,
            uuid: episode.uuid,
            field: "view",
            userID: uid,
            episode: episode,
          ),
        );
      }
      _patchEpisode(
        episode.uuid,
        (e) => e.copyWith(
          isViewed: true,
          stats: e.stats.copyWith(
            listenersCount: e.stats.listenersCount + 1,
          ),
        ),
      );
    }

    final latestRaw = _episodeByUuid(episode.uuid) ?? episode;
    final latest = latestRaw.copyWith(
      source:
          latestRaw.contentType == ContentType.rss ? "RSS" : "Published",
    );
    final shouldOpenVideoOverlay =
        (latest.contentType == ContentType.youtube ||
            latest.contentType == ContentType.video) &&
            latest.mediaUrl.trim().isNotEmpty;
    if (shouldOpenVideoOverlay) {
      _playTransitionInFlight = true;
      HapticFeedback.lightImpact();
      showDialog<void>(
        context: context,
        builder: (dialogContext) => VideoOverlay(
          activeVideoEpisode: latest,
          useTelevisionChrome: VideoOverlay.useTelevisionChromeFor(latest),
        ),
      ).whenComplete(() {
        if (mounted) _playTransitionInFlight = false;
      });
      return;
    }

    final queue = _playbackQueue(latest);
    if (queue.isEmpty) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }

    _playTransitionInFlight = true;
    HapticFeedback.lightImpact();
    widget.onSelectNew(latest, Duration.zero, queue);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _playTransitionInFlight = false;
        return;
      }
      Navigator.of(context).pop();
      _endPlayTransitionSoon();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          _buildAppBar(context),
          SliverToBoxAdapter(
            child: Transform.translate(
              offset: const Offset(0, -22),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                child: ColoredBox(
                  color: theme.scaffoldBackgroundColor,
                  child: ChannelInfo(
                    series: widget.series,
                    episodeCount: _allEpisodes.length,
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 22,
                    decoration: BoxDecoration(
                      color: AppColors.primary2,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      AppTexts.episodes,
                      style: (isDark ? AppTextStyles.font16White : AppTextStyles.font16Black)
                          .copyWith(fontWeight: FontWeight.w800, fontSize: 18),
                    ),
                  ),
                  Text(
                    AppTexts.episodesCount(_allEpisodes.length),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white54 : Colors.black45,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final ep = _allEpisodes[index];
                return EpisodeItem(
                  ep: ep,
                  allEpisodes: _allEpisodes,
                  onTap: () => _onEpisodeSelected(ep),
                  onLike: _onEpisodeLike,
                  onComment: _onEpisodeComment,
                );
              }, childCount: _allEpisodes.length),
            ),
          ),
          if (_isLoadingRss && _rssStreamBuffer.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : AppColors.primary2.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                    child: Column(
                      children: [
                        const SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(
                            color: AppColors.primary2,
                            strokeWidth: 3,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          AppTexts.loading,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: isDark ? Colors.white70 : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    return SliverAppBar(
      expandedHeight: 248 + topPad * 0.35,
      pinned: true,
      stretch: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: AppColors.primary2,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Colors.white,
      iconTheme: const IconThemeData(color: Colors.white),
      leading: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.28),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
          ),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        stretchModes: const [StretchMode.zoomBackground, StretchMode.blurBackground],
        titlePadding: const EdgeInsetsDirectional.only(start: 52, bottom: 14, end: 16),
        centerTitle: false,
        title: Text(
          widget.series.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 17,
            letterSpacing: -0.2,
            shadows: [
              Shadow(offset: Offset(0, 1), blurRadius: 6, color: Colors.black54),
            ],
          ),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: NetworkImageUrlOptimizer.optimize(
                widget.series.imageUrl,
                NetworkImagePreset.player,
              ),
              fit: BoxFit.cover,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.55),
                    Colors.black.withValues(alpha: 0.12),
                    Colors.black.withValues(alpha: 0.82),
                  ],
                  stops: const [0.0, 0.42, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
