import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:liste/core/global/rss_cache_manager.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/deferred_grid_cover_image.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/episode_sheet_order.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_button.dart';
import '../../../../../screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_event.dart';
import '../controller/home_bloc.dart';
import '../controller/home_event.dart';
import '../controller/home_state.dart';

class PodcastGridItem extends StatelessWidget {
  final EpisodeModel podcast;
  final List<EpisodeModel> allEpisodes;
  final String? podcastSeriesUuid;

  final void Function(EpisodeModel episode, List<EpisodeModel> queueEpisodes)
  onSelected;
  final EpisodeModel? podcastSelected;
  final List<String> favUUIDS;
  final bool? published;
  final double? avgRating;
  final PodcastSeriesModel? podcastSeriesModel;
  final bool hideEpisodes;

  const PodcastGridItem({
    super.key,
    required this.podcast,
    required this.allEpisodes,
    required this.onSelected,
    required this.podcastSelected,
    required this.favUUIDS,
    this.podcastSeriesUuid,
    this.published,
    this.avgRating,
    this.podcastSeriesModel,
    this.hideEpisodes = false,
  });

  static bool _isValidUrl(String? imageUrl) {
    if (imageUrl == null) return false;
    var trimmed = imageUrl.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.startsWith('//')) trimmed = 'https:$trimmed';

    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || !uri.isAbsolute) return false;
    if (uri.host.isEmpty) return false;

    final scheme = uri.scheme.toLowerCase();
    // Allow http and https; hosts like Buzzsprout/Pippa are normal podcast CDNs.
    if (scheme != 'http' && scheme != 'https') return false;

    final path = uri.path.toLowerCase();
    const notImages = [
      '.mp3',
      '.m4a',
      '.wav',
      '.aac',
      '.ogg',
      '.opus',
      '.mp4',
      '.mov',
      '.webm',
      '.xml',
      '.rss',
      '.json',
      '.html',
      '.htm',
      '.pdf',
    ];
    for (final ext in notImages) {
      if (path.endsWith(ext)) return false;
    }
    return true;
  }

  static String _cleanTitle(String raw) {
    final document = html_parser.parse(raw);
    return document.body?.text.trim() ?? raw.trim();
  }

  PodcastSeriesModel? _seriesFromEpisode() {
    final uuid = (podcastSeriesUuid ?? '').trim();
    final userId = (podcast.userId ?? '').trim();
    final podcastName = podcast.podcastName.trim();
    final title = _cleanTitle(podcast.title);
    final name = podcastName.isNotEmpty ? podcastName : title;
    if (uuid.isEmpty && userId.isEmpty && name.isEmpty) return null;
    return PodcastSeriesModel(
      uuid: uuid.isNotEmpty
          ? uuid
          : (userId.isNotEmpty ? userId : name.toLowerCase()),
      name: name.isNotEmpty ? name : AppTexts.podcast,
      description: '',
      popularityRank: '0',
      imageUrl: podcast.imageUrl,
      episodes: allEpisodes,
      genres: podcast.categoryName.trim().isEmpty
          ? const []
          : [podcast.categoryName.trim()],
      userId: userId.isNotEmpty ? userId : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final rawImageUrl = podcast.imageUrl.trim();
    final optimizedImageUrl = NetworkImageUrlOptimizer.optimize(
      rawImageUrl,
      NetworkImagePreset.thumb,
    );
    final skipGridDeferral = NetworkImageUrlOptimizer.gridCoverCanSkipDeferral(
      optimizedImageUrl,
    );
    final isFav = favUUIDS.contains(podcast.uuid);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final title = _cleanTitle(podcastSeriesModel?.name ?? podcast.title);
    final episodeCount = allEpisodes.length;
    final hasEpisodes = episodeCount > 0;
    final wishlistSeries = podcastSeriesModel ?? _seriesFromEpisode();

    return Material(
      color: Colors.transparent,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.1),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: InkWell(
                  onTap: () => onSelected(podcast, allEpisodes),
                  onDoubleTap: () {
                    context.read<FavBloc>().add(
                      ToggleFavEvent(
                        episode: podcast,
                        podcastSerisec: allEpisodes,
                      ),
                    );
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _PodcastCardCover(
                        imageUrl: optimizedImageUrl,
                        hasValidUrl: _isValidUrl(podcast.imageUrl),
                        isDark: isDark,
                        itemKey: podcast.uuid,
                        skipDeferral: skipGridDeferral,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x1A000000),
                              Colors.transparent,
                              Colors.transparent,
                              Color(0xE6000000),
                            ],
                            stops: [0.0, 0.35, 0.55, 1.0],
                          ),
                        ),
                      ),
                      if (!_isValidUrl(podcast.imageUrl))
                        const Center(child: _MissingCoverIcon()),
                    ],
                  ),
                ),
              ),
              if (avgRating != null && avgRating! > 0)
                Positioned(
                  top: 8,
                  left: 8,
                  child: IgnorePointer(
                    child: _GlassChip(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 12,
                            color: AppColors.amberTwo,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            avgRating!.toStringAsFixed(1),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 8,
                right: 8,
                child: Column(
                  children: [
                    _FavButton(
                      isFav: isFav,
                      onTap: () {
                        context.read<FavBloc>().add(
                          ToggleFavEvent(
                            episode: podcast,
                            podcastSerisec: allEpisodes,
                          ),
                        );
                      },
                    ),
                    if (wishlistSeries != null) ...[
                      const SizedBox(height: 6),
                      ShowWishlistMiniButton(series: wishlistSeries),
                    ],
                  ],
                ),
              ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IgnorePointer(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (!hideEpisodes)
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => showEpisodesDialog(context),
                              child: _GlassChip(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.queue_music_rounded,
                                      size: 13,
                                      color: Colors.white.withValues(
                                        alpha: hasEpisodes ? 0.95 : 0.6,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        AppTexts.allEpisodes,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: hasEpisodes ? 0.92 : 0.65,
                                          ),
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        const SizedBox(width: 8),
                        _PlayButton(
                          onTap: () => onSelected(podcast, allEpisodes),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void showEpisodesDialog(BuildContext context) {
    final series = podcastSeriesModel ?? _seriesFromEpisode();
    PodcastEpisodesSheet.show(
      context,
      seriesUuid: podcastSeriesUuid,
      initialEpisodes: allEpisodes,
      seriesCoverUrl: () {
        final fromEpisode = podcast.imageUrl.trim();
        if (fromEpisode.isNotEmpty) return fromEpisode;
        return (podcastSeriesModel?.imageUrl ?? '').trim();
      }(),
      onSelected: onSelected,
      series: series,
    );
  }
}

class PodcastEpisodesSheet {
  static Future<void> show(
    BuildContext context, {
    required String? seriesUuid,
    required List<EpisodeModel> initialEpisodes,
    required String seriesCoverUrl,
    required void Function(EpisodeModel episode, List<EpisodeModel> queueEpisodes)
        onSelected,
    PodcastSeriesModel? series,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return BlocProvider.value(
          value: context.read<HomeBloc>(),
          child: _EpisodesDialogContent(
            podcastSeriesUuid: seriesUuid,
            initialEpisodes: initialEpisodes,
            seriesCoverUrl: seriesCoverUrl,
            onSelected: onSelected,
            series: series,
          ),
        );
      },
    );
  }
}

class _PodcastCardCover extends StatelessWidget {
  const _PodcastCardCover({
    required this.imageUrl,
    required this.hasValidUrl,
    required this.isDark,
    required this.itemKey,
    required this.skipDeferral,
  });

  final String imageUrl;
  final bool hasValidUrl;
  final bool isDark;
  final String itemKey;
  final bool skipDeferral;

  @override
  Widget build(BuildContext context) {
    final fallback = _PodcastNoImageCover(isDark: isDark);
    if (hasValidUrl) {
      return DeferredGridCoverImage(
        key: ValueKey('cover_$itemKey'),
        itemKey: itemKey,
        imageUrl: imageUrl,
        isDark: isDark,
        skipDeferral: skipDeferral,
        errorFallback: fallback,
      );
    }
    return fallback;
  }
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.38),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: child,
      ),
    );
  }
}

class _FavButton extends StatelessWidget {
  const _FavButton({required this.isFav, required this.onTap});

  final bool isFav;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.38),
          shape: BoxShape.circle,
          border: Border.all(
            color: isFav
                ? AppColors.redBlood.withValues(alpha: 0.6)
                : Colors.white.withValues(alpha: 0.18),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(
            isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: isFav ? AppColors.redBlood : Colors.white,
            size: 16,
          ),
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.primary2],
          ),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary2.withValues(alpha: 0.45),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: const Icon(
          Icons.play_arrow_rounded,
          color: Colors.white,
          size: 22,
        ),
      ),
    );
  }
}

class _EpisodesDialogContent extends StatefulWidget {
  final String? podcastSeriesUuid;
  final List<EpisodeModel> initialEpisodes;

  /// Used when [EpisodeModel.imageUrl] is empty for a row (common from GraphQL lists).
  final String seriesCoverUrl;
  final void Function(EpisodeModel episode, List<EpisodeModel> queueEpisodes)
  onSelected;
  final PodcastSeriesModel? series;

  const _EpisodesDialogContent({
    required this.podcastSeriesUuid,
    required this.initialEpisodes,
    required this.seriesCoverUrl,
    required this.onSelected,
    this.series,
  });

  @override
  State<_EpisodesDialogContent> createState() => _EpisodesDialogContentState();
}

class _EpisodesDialogContentState extends State<_EpisodesDialogContent> {
  int _lastRequestedPage = 1;
  List<EpisodeModel> _rssEpisodes = const [];
  bool _loadingRss = false;
  final _order = EpisodeSheetOrderState();

  List<EpisodeModel> _orderedEpisodes(List<EpisodeModel> episodes) {
    return _order.apply(episodes);
  }

  String _resolveEpisodeArtUrl(EpisodeModel ep, List<EpisodeModel> list) {
    for (final candidate in [
      ep.imageUrl,
      widget.seriesCoverUrl,
      for (final e in list) e.imageUrl,
    ]) {
      final raw = candidate.trim();
      final url = raw.startsWith('//') ? 'https:$raw' : raw;
      if (PodcastGridItem._isValidUrl(url)) return url;
    }
    return '';
  }

  @override
  void initState() {
    super.initState();
    if (widget.podcastSeriesUuid != null) {
      final state = context.read<HomeBloc>().state;
      final existingEpisodes = state.podcastEpisodes[widget.podcastSeriesUuid];
      _lastRequestedPage =
          state.podcastEpisodesPage[widget.podcastSeriesUuid] ?? 1;

      if (existingEpisodes == null || existingEpisodes.isEmpty) {
        context.read<HomeBloc>().add(
          GetPodcastEpisodesEvent(uuid: widget.podcastSeriesUuid!, page: 1),
        );
      }
    }
    unawaited(_expandRssIfNeeded());
  }

  String? _rssFeedUrl() {
    for (final episode in [
      ...widget.initialEpisodes,
      ...?widget.series?.episodes,
    ]) {
      final media = episode.mediaUrl.trim();
      if (media.isEmpty) continue;
      if (episode.isRssPlaceholder ||
          EpisodeModel.looksLikeRssFeedUrl(media)) {
        return media;
      }
    }
    return null;
  }

  List<EpisodeModel> _decorateRss(
    List<EpisodeModel> parsed, {
    required String ownerId,
  }) {
    return [
      for (final episode in parsed)
        if (episode.isListableEpisode)
          episode.copyWith(
            podcastName: episode.podcastName.trim().isNotEmpty
                ? episode.podcastName
                : (widget.series?.name ?? ''),
            imageUrl: episode.imageUrl.trim().isNotEmpty
                ? episode.imageUrl
                : widget.seriesCoverUrl,
            source: 'RSS',
            userId: episode.userId ??
                (ownerId.isEmpty ? episode.userId : ownerId),
          ),
    ];
  }

  Future<void> _expandRssIfNeeded() async {
    final feedUrl = _rssFeedUrl();
    if (feedUrl == null) return;

    setState(() => _loadingRss = true);
    final ownerId = (widget.series?.userId ?? '').trim().isNotEmpty
        ? widget.series!.userId!.trim()
        : (widget.podcastSeriesUuid ?? widget.series?.uuid ?? '').trim();
    final cache = RssCacheManager();

    try {
      // Paint cache first, then always re-fetch so newly published RSS items show.
      final cached = await cache.getCachedEpisodeModels(feedUrl);
      if (cached != null && cached.isNotEmpty && mounted) {
        setState(() {
          _rssEpisodes = _decorateRss(cached, ownerId: ownerId);
        });
      }

      final parsed = await RssParser.parseRss(
        feedUrl,
        userId: ownerId.isEmpty ? null : ownerId,
        bypassHttpCache: true,
      );
      if (parsed.isEmpty) {
        if (mounted) setState(() => _loadingRss = false);
        return;
      }
      await cache.cacheEpisodeModels(feedUrl, parsed);
      if (!mounted) return;
      setState(() {
        _rssEpisodes = _decorateRss(parsed, ownerId: ownerId);
        _loadingRss = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingRss = false);
    }
  }

  List<EpisodeModel> _mergeWithRss(List<EpisodeModel> base) {
    if (_rssEpisodes.isEmpty) return base;
    final byId = <String, EpisodeModel>{
      for (final episode in base)
        if (episode.isListableEpisode) episode.uuid: episode,
    };
    for (final episode in _rssEpisodes) {
      byId.putIfAbsent(episode.uuid, () => episode);
    }
    return byId.values.toList();
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (widget.podcastSeriesUuid == null) return false;
    if (notification is! ScrollUpdateNotification &&
        notification is! ScrollEndNotification) {
      return false;
    }
    if (!_isNearBottom(notification.metrics)) return false;

    final state = context.read<HomeBloc>().state;
    final reachedMax =
        state.podcastEpisodesHasReachedMax[widget.podcastSeriesUuid] ?? false;
    final isLoading =
        state.podcastEpisodesRequestState == RequestState.loading;
    final nextPage =
        (state.podcastEpisodesPage[widget.podcastSeriesUuid] ?? 1) + 1;

    if (!reachedMax && !isLoading && nextPage > _lastRequestedPage) {
      _lastRequestedPage = nextPage;
      context.read<HomeBloc>().add(
        GetPodcastEpisodesEvent(
          uuid: widget.podcastSeriesUuid!,
          page: nextPage,
        ),
      );
    }
    return false;
  }

  bool _isNearBottom(ScrollMetrics metrics) {
    if (metrics.maxScrollExtent <= 0) return false;
    return metrics.pixels >= metrics.maxScrollExtent * 0.9;
  }

  bool _looksLikeNetworkIssue(String? message) {
    if (message == null || message.trim().isEmpty) return true;
    final m = message.toLowerCase();
    return m.contains('internet') ||
        m.contains('network') ||
        m.contains('timeout') ||
        m.contains('connection') ||
        m.contains('socket') ||
        m.contains('host lookup') ||
        m.contains('failed host') ||
        m.contains('timed out');
  }

  String _messageForEpisodeLoadFailure(HomeState state) {
    if (_looksLikeNetworkIssue(state.error)) return AppTexts.noInternet;
    return state.error?.trim().isNotEmpty == true
        ? state.error!.trim()
        : AppTexts.problemLoadingPodcast;
  }

  void _retryEpisodesFetch(HomeBloc bloc, HomeState state) {
    final uuid = widget.podcastSeriesUuid;
    if (uuid == null) return;

    final blocList = state.podcastEpisodes[uuid];
    final hasServerList = blocList != null && blocList.isNotEmpty;

    if (!hasServerList) {
      bloc.add(GetPodcastEpisodesEvent(uuid: uuid, page: 1));
      return;
    }

    final loadedPage = state.podcastEpisodesPage[uuid] ?? 1;
    bloc.add(GetPodcastEpisodesEvent(uuid: uuid, page: loadedPage + 1));
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (_, scrollController) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: HomePageTheme.canvas,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.primary2.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppTexts.allEpisodes2,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: HomePageTheme.inkPrimary,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          BlocBuilder<HomeBloc, HomeState>(
                            buildWhen: (p, c) =>
                                p.podcastEpisodes[widget.podcastSeriesUuid] !=
                                    c.podcastEpisodes[widget.podcastSeriesUuid],
                            builder: (context, state) {
                              final base = widget.podcastSeriesUuid != null
                                  ? (state.podcastEpisodes[
                                          widget.podcastSeriesUuid] ??
                                      widget.initialEpisodes)
                                  : widget.initialEpisodes;
                              final episodes =
                                  _orderedEpisodes(_mergeWithRss(base));
                              return Text(
                                AppTexts.episodesCount(episodes.length),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: HomePageTheme.inkPrimary
                                      .withValues(alpha: 0.55),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    if (widget.series != null)
                      ShowWishlistIconButton(series: widget.series!),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close_rounded,
                        color: HomePageTheme.inkPrimary.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: BlocBuilder<HomeBloc, HomeState>(
                  buildWhen: (p, c) =>
                      p.podcastEpisodes[widget.podcastSeriesUuid] !=
                          c.podcastEpisodes[widget.podcastSeriesUuid] ||
                      p.podcastEpisodesRequestState !=
                          c.podcastEpisodesRequestState ||
                      p.error != c.error,
                  builder: (context, state) {
                    final base = widget.podcastSeriesUuid != null
                        ? (state.podcastEpisodes[widget.podcastSeriesUuid] ??
                              widget.initialEpisodes)
                        : widget.initialEpisodes;
                    final ordered = _orderedEpisodes(_mergeWithRss(base));
                    final episodes = _order.visible(ordered);

                    final loading =
                        state.podcastEpisodesRequestState ==
                            RequestState.loading ||
                        (_loadingRss && episodes.isEmpty);
                    final failed =
                        state.podcastEpisodesRequestState ==
                        RequestState.error;

                    if (episodes.isEmpty && loading) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.primary2,
                          ),
                        ),
                      );
                    }

                    if (episodes.isEmpty &&
                        failed &&
                        widget.podcastSeriesUuid != null) {
                      return _EpisodesErrorBody(
                        message: _messageForEpisodeLoadFailure(state),
                        onRetry: () => _retryEpisodesFetch(
                          context.read<HomeBloc>(),
                          state,
                        ),
                      );
                    }

                    if (episodes.isEmpty && !loading && !failed) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            AppTexts.noEpsiodesYet,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: HomePageTheme.inkPrimary.withValues(
                                alpha: 0.55,
                              ),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (episodes.length > 1 || _order.focusedId != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                            child: EpisodeSheetOrderBar(
                              order: _order.order,
                              onChanged: (next) {
                                if (next == _order.order &&
                                    _order.focusedId == null) {
                                  return;
                                }
                                setState(() => _order.select(next));
                              },
                              onRandom: () => setState(
                                () => _order.showRandom(ordered),
                              ),
                            ),
                          ),
                        if (failed && episodes.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: Material(
                              color: const Color(0xFFFFEBEE),
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.cloud_off_outlined,
                                      size: 20,
                                      color: Color(0xFFE53935),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _messageForEpisodeLoadFailure(state),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFFB71C1C),
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => _retryEpisodesFetch(
                                        context.read<HomeBloc>(),
                                        state,
                                      ),
                                      child: Text(AppTexts.tryAgain),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        Expanded(
                          child: NotificationListener<ScrollNotification>(
                            onNotification: _onScrollNotification,
                            child: ListView.separated(
                              controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: episodes.length + (loading ? 1 : 0),
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              if (index >= episodes.length) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primary2,
                                      ),
                                    ),
                                  ),
                                );
                              }

                              final ep = episodes[index];
                              final rawArt = _resolveEpisodeArtUrl(
                                ep,
                                episodes,
                              );
                              final isQuran = isQuranEpisode(ep);
                              final isYoutube =
                                  ep.contentType == ContentType.youtube;

                              return _EpisodeSheetTile(
                                episode: ep,
                                series: episodes,
                                title: cleanHtml(ep.title),
                                index: index,
                                imageUrl: rawArt,
                                isQuran: isQuran,
                                isYoutube: isYoutube,
                                onTap: () {
                                  widget.onSelected(ep, ordered);
                                  Navigator.pop(context);
                                },
                              );
                            },
                          ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String cleanHtml(String htmlText) {
    final document = html_parser.parse(htmlText);
    return document.body?.text.trim() ?? '';
  }
}

class _EpisodesErrorBody extends StatelessWidget {
  const _EpisodesErrorBody({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: HomePageTheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: HomePageTheme.hairline),
            ),
            child: Icon(
              Icons.wifi_off_rounded,
              size: 32,
              color: HomePageTheme.inkPrimary.withValues(alpha: 0.35),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: HomePageTheme.inkPrimary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 20),
            label: Text(AppTexts.tryAgain),
          ),
        ],
      ),
    );
  }
}

class _EpisodeSheetTile extends StatelessWidget {
  const _EpisodeSheetTile({
    required this.episode,
    required this.series,
    required this.title,
    required this.index,
    required this.imageUrl,
    required this.isQuran,
    required this.isYoutube,
    required this.onTap,
  });

  final EpisodeModel episode;
  final List<EpisodeModel> series;
  final String title;
  final int index;
  final String imageUrl;
  final bool isQuran;
  final bool isYoutube;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final showImage = !isQuran &&
        imageUrl.trim().isNotEmpty &&
        PodcastGridItem._isValidUrl(imageUrl);
    final isFav = context.select<FavBloc, bool>(
      (bloc) => bloc.state.favListUUIDS.contains(episode.uuid),
    );

    return Material(
      color: HomePageTheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: HomePageTheme.hairline),
            boxShadow: HomePageTheme.cardShadow,
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: isQuran
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.primary.withValues(alpha: 0.85),
                                  AppColors.primary2,
                                ],
                              ),
                            ),
                            child: const Icon(
                              Icons.auto_stories_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          )
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              const _EpisodeThumbFallback(),
                              if (showImage)
                                CompactCachedImage(
                                  imageUrl: imageUrl,
                                  width: 52,
                                  height: 52,
                                  preset: NetworkImagePreset.mini,
                                  errorWidget: (_) => const SizedBox.shrink(),
                                ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppTexts.episodeFullLabel('${index + 1}'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: HomePageTheme.inkPrimary.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  tooltip: isFav ? AppTexts.removeFromFav : AppTexts.addToFav,
                  onPressed: () {
                    context.read<FavBloc>().add(
                      ToggleFavEvent(
                        episode: episode,
                        podcastSerisec: series,
                      ),
                    );
                  },
                  icon: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFav
                        ? AppColors.redBlood
                        : HomePageTheme.inkPrimary.withValues(alpha: 0.45),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isYoutube
                          ? [const Color(0xFFFF5252), const Color(0xFFD32F2F)]
                          : [AppColors.primary, AppColors.primary2],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isYoutube
                        ? Icons.play_circle_fill_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: isYoutube ? 20 : 22,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EpisodeThumbFallback extends StatelessWidget {
  const _EpisodeThumbFallback();

  @override
  Widget build(BuildContext context) {
    return _PodcastNoImageCover(
      isDark: HomePageTheme.isDark,
      compact: true,
    );
  }
}

class _PodcastNoImageCover extends StatelessWidget {
  const _PodcastNoImageCover({
    required this.isDark,
    this.compact = false,
  });

  final bool isDark;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: HomePageTheme.surfaceMuted,
      child: Center(
        child: _MissingCoverIcon(compact: compact),
      ),
    );
  }
}

class _MissingCoverIcon extends StatelessWidget {
  const _MissingCoverIcon({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 36.0 : 58.0;
    final iconSize = compact ? 20.0 : 32.0;
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.primary2,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.headphones,
        color: Colors.white,
        size: iconSize,
      ),
    );
  }
}
