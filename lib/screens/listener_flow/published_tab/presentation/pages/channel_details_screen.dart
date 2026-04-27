import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/utils/app_colors.dart';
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
  });

  final bool isLiked;
  final bool isViewed;
  final bool isReviewed;
  final bool isCommented;

  static String cacheKey(String publisherId, String viewerUid, String episodeUuid) =>
      '$publisherId::$viewerUid::$episodeUuid';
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
  StreamSubscription? _rssSubscription;
  Timer? _hydrateDebounce;

  bool _isLoadingRss = false;
  final int _pageSize = 20;
  final ScrollController _scrollController = ScrollController();
  int _hydrateGeneration = 0;
  int _reviewHydrateGeneration = 0;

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
    );
  }

  void _writeInteractionCacheFromEpisode(EpisodeModel e) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final key = _CachedEpisodeInteraction.cacheKey(_publisherId, uid, e.uuid);
    _publishedChannelInteractionCache[key] = _CachedEpisodeInteraction(
      isLiked: e.isLiked,
      isViewed: e.isViewed,
      isReviewed: e.isReviewed,
      isCommented: e.isCommented,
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

  void _initRssStream() {
    final rssPlaceholder = widget.series.episodes.firstWhere(
      (e) => e.contentType == ContentType.rss,
      orElse: () => widget.series.episodes.first,
    );

    if (rssPlaceholder.mediaUrl.isEmpty) return;

    setState(() => _isLoadingRss = true);

    _rssSubscription =
        RssParser.parseRssStream(
          rssPlaceholder.mediaUrl,
          userId: widget.userId,
        ).listen(
          (episode) {
            _rssStreamBuffer.add(episode);

            if (_allEpisodes.length < _pageSize) {
              setState(() {
                _allEpisodes.add(_applyInteractionCacheToEpisode(episode));
              });
            }
          },
          onDone: () {
            if (!mounted) return;
            setState(() => _isLoadingRss = false);
            unawaited(_hydrateInteractionFlags());
            unawaited(_hydrateReviews());
          },
        );
  }

  void _loadMoreFromBuffer() {
    if (_allEpisodes.length >= _rssStreamBuffer.length && !_isLoadingRss) {
      return;
    }

    final nextItems = _rssStreamBuffer
        .skip(_allEpisodes.length)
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
    _hydrateGeneration++;
    _reviewHydrateGeneration++;
    _rssSubscription?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  String get _publisherId {
    final u = widget.series.userId;
    if (u != null && u.isNotEmpty) return u;
    return widget.userId;
  }

  /// Keeps list + RSS buffer in sync so icons stay filled after interaction.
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

  void _onEpisodeLike(EpisodeModel ep) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      Toasts.displayToast("Please login first");
      return;
    }
    if (ep.isLiked) return;
    _patchEpisode(
      ep.uuid,
      (e) => e.copyWith(
        isLiked: true,
        stats: e.stats.copyWith(likesCount: e.stats.likesCount + 1),
      ),
    );
    final username =
        context.read<ProfileBloc>().state.userModel?.username ?? "User";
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
    Toasts.displayToast("Like sent");
  }

  Future<void> _onEpisodeComment(EpisodeModel ep) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      Toasts.displayToast("Please login first");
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
    final shouldOpenYoutubeOverlay =
        latest.contentType == ContentType.youtube &&
        latest.mediaUrl.trim().isNotEmpty;
    if (shouldOpenYoutubeOverlay) {
      showDialog<void>(
        context: context,
        builder: (context) => VideoOverlay(activeVideoEpisode: latest),
      );
      return;
    }

    widget.onSelectNew(latest, Duration.zero, _allEpisodes);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: ChannelInfo(series: widget.series)),
          SliverList(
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
          if (_isLoadingRss)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary2),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 260,
      pinned: true,
      backgroundColor: AppColors.primary2,
      flexibleSpace: FlexibleSpaceBar(
        background: CachedNetworkImage(
          imageUrl: widget.series.imageUrl,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
