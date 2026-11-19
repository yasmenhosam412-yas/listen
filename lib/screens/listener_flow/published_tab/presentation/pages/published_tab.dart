import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/rss_cache_manager.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/published_category_chips.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/published_cover_card.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/published_empty_state.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/published_header.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/published_loading_shimmer.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/published_quick_listen_tile.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';

import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_state.dart';
import '../manager/publish_bloc.dart';
import '../manager/publish_event.dart';
import '../manager/publish_state.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/talker_episodes_sheet.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'channel_details_screen.dart';

class PublishedTab extends StatefulWidget {
  final Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  )
  onSelectNew;
  final Function(EpisodeModel episode, int progress) onComplete;

  const PublishedTab({
    super.key,
    required this.onSelectNew,
    required this.onComplete,
  });

  @override
  State<PublishedTab> createState() => _PublishedTabState();
}

class _PublishedTabState extends State<PublishedTab>
    with AutomaticKeepAliveClientMixin {
  static const double _featuredCardWidth = 148;
  static const double _seriesCardWidth = 128;
  static const double _cardAspect = 0.72;

  final Map<String, List<EpisodeModel>> _rssEpisodes = {};
  final Map<String, bool> _isLoadingRss = {};
  String _searchQuery = '';
  String? _selectedCategory;

  List<EpisodeModel> _quickListenItems = [];
  final Map<String, List<EpisodeModel>> _episodeToSeriesEpisodes = {};
  final Map<String, String> _episodeToSeriesName = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData({bool clearMemory = false}) {
    if (clearMemory) {
      setState(() {
        _rssEpisodes.clear();
        _isLoadingRss.clear();
        _quickListenItems.clear();
        _episodeToSeriesEpisodes.clear();
        _episodeToSeriesName.clear();
      });
    }
    context.read<PublishBloc>().add(GetAllPublishedEvent());
  }

  void _generateQuickListen(List<PodcastSeriesModel> podcasts) {
    if (podcasts.isEmpty) return;

    final allEpisodes = <EpisodeModel>[];
    _episodeToSeriesEpisodes.clear();
    _episodeToSeriesName.clear();

    for (final series in podcasts) {
      final sourceEpisodes = _getDisplayEpisodes(series);
      for (final ep in sourceEpisodes) {
        if (ep.contentType == ContentType.rss) continue;
        if (ep.mediaUrl.isEmpty) continue;

        allEpisodes.add(ep);
        _episodeToSeriesEpisodes[ep.uuid] = sourceEpisodes;
        _episodeToSeriesName[ep.uuid] = series.name;
      }
    }

    if (allEpisodes.isEmpty) return;

    final shuffled = List<EpisodeModel>.from(allEpisodes)..shuffle(Random());
    setState(() => _quickListenItems = shuffled.take(3).toList());
  }

  List<EpisodeModel> _getDisplayEpisodes(PodcastSeriesModel series) {
    final enrichedEpisodes = _rssEpisodes[series.uuid];
    final displayEpisodes = <EpisodeModel>[];
    final processedUuids = <String>{};

    if (enrichedEpisodes != null) {
      final firestoreMap = {
        for (final e in series.episodes)
          if (e.contentType != ContentType.rss) e.uuid: e,
      };

      for (final ep in enrichedEpisodes) {
        if (!ep.isListableEpisode) continue;
        if (processedUuids.contains(ep.uuid)) continue;
        processedUuids.add(ep.uuid);

        final existing = firestoreMap[ep.uuid];
        displayEpisodes.add(
          ep.copyWith(
            stats: existing?.stats,
            interactions: existing?.interactions,
            reviews: existing?.reviews,
            isLiked: existing?.isLiked,
            isCommented: existing?.isCommented,
            isReviewed: existing?.isReviewed,
            isViewed: existing?.isViewed,
            categoryName: existing?.categoryName,
            source: 'RSS',
          ),
        );
      }
    }

    for (final ep in series.episodes) {
      if (!ep.isListableEpisode) continue;
      if (processedUuids.contains(ep.uuid)) continue;
      displayEpisodes.add(ep);
      processedUuids.add(ep.uuid);
    }

    return displayEpisodes;
  }

  int _playableEpisodeCount(PodcastSeriesModel series) {
    return _getDisplayEpisodes(series)
        .where((e) => e.isListableEpisode)
        .length;
  }

  Future<void> _fetchRssEpisodes(
    String url,
    String uuid, {
    required String ownerId,
  }) async {
    final cached = await RssCacheManager().getCachedEpisodeModels(url);
    if (cached != null && cached.isNotEmpty) {
      if (mounted) {
        setState(() {
          _rssEpisodes[uuid] = cached;
          _generateQuickListen(
            context.read<PublishBloc>().state.publishedPodcasts,
          );
        });
      }
    }
    if (await RssCacheManager().isFresh(url)) return;

    if (_isLoadingRss[uuid] ?? false) return;

    _isLoadingRss[uuid] = true;
    try {
      final safeOwnerId = ownerId.isNotEmpty ? ownerId : uuid;
      final baseEpisodes = await RssParser.parseRss(
        url,
        userId: safeOwnerId,
      );

      if (baseEpisodes.isEmpty) {
        if (mounted) setState(() => _isLoadingRss[uuid] = false);
        return;
      }

      await RssCacheManager().cacheEpisodeModels(url, baseEpisodes);

      if (mounted) {
        setState(() {
          _rssEpisodes[uuid] = baseEpisodes;
          _isLoadingRss[uuid] = false;
          _generateQuickListen(
            context.read<PublishBloc>().state.publishedPodcasts,
          );
        });
      }
    } catch (e) {
      debugPrint('Error fetching RSS episodes: $e');
      if (mounted) setState(() => _isLoadingRss[uuid] = false);
    }
  }

  void _openChannelDetails(PodcastSeriesModel series) {
    final displayEpisodes = _getDisplayEpisodes(series);
    final rssPlaceholders = series.episodes
        .where((e) => e.contentType == ContentType.rss)
        .toList();
    final channelEpisodes = displayEpisodes.any(
          (e) => e.contentType == ContentType.rss,
        )
        ? displayEpisodes
        : [...displayEpisodes, ...rssPlaceholders];
    final opened = series.copyWith(episodes: channelEpisodes);

    TalkerEpisodesSheet.show(
      context,
      series: opened,
      // Include placeholders so the sheet can expand the RSS feed itself.
      episodes: [
        ...displayEpisodes,
        for (final episode in rssPlaceholders)
          if (!displayEpisodes.any((e) => e.uuid == episode.uuid)) episode,
      ],
      onSelected: (episode, queue) => _onTalkerEpisodeSelected(episode, queue),
      onOpenChannel: () => _pushChannelDetails(opened),
    );
  }

  void _pushChannelDetails(PodcastSeriesModel series) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChannelDetailsScreen(
          series: series,
          onSelectNew: widget.onSelectNew,
          userId: (series.userId?.isNotEmpty == true)
              ? series.userId!
              : series.uuid,
        ),
      ),
    );
  }

  void _onTalkerEpisodeSelected(
    EpisodeModel episode,
    List<EpisodeModel> queue,
  ) {
    final sourced = [
      for (final item in queue)
        item.copyWith(
          source: item.contentType == ContentType.rss ? 'RSS' : 'Published',
        ),
    ];
    final latest = sourced.firstWhere(
      (item) => item.uuid == episode.uuid,
      orElse: () => episode.copyWith(
        source: episode.contentType == ContentType.rss ? 'RSS' : 'Published',
      ),
    );
    if (VideoOverlay.opensFor(latest)) {
      VideoOverlay.show(
        context,
        latest,
        useTelevisionChrome: VideoOverlay.useTelevisionChromeFor(latest),
      );
      return;
    }
    widget.onSelectNew(latest, Duration.zero, sourced);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.surface,
        body: SafeArea(
          bottom: false,
          child: BlocListener<PublishBloc, PublishState>(
            listener: (context, state) {
              if (state.requestState != RequestState.loaded) return;

              _generateQuickListen(state.publishedPodcasts);

              for (final series in state.publishedPodcasts) {
                final hasRss = series.episodes.any(
                  (e) => e.contentType == ContentType.rss,
                );
                if (!hasRss) continue;

                final rssEp = series.episodes.firstWhere(
                  (e) => e.contentType == ContentType.rss,
                );
                final ownerId = (series.userId != null && series.userId!.isNotEmpty)
                    ? series.userId!
                    : series.uuid;
                _fetchRssEpisodes(
                  rssEp.mediaUrl,
                  series.uuid,
                  ownerId: ownerId,
                );
              }
            },
            child: BlocBuilder<PublishBloc, PublishState>(
              buildWhen: (prev, curr) =>
                  prev.publishedPodcasts != curr.publishedPodcasts ||
                  prev.requestState != curr.requestState,
              builder: (context, state) {
                final allCategories = state.publishedPodcasts
                    .expand((p) => p.genres)
                    .where((g) => g.isNotEmpty)
                    .toSet()
                    .toList();

                final isInitialLoading =
                    (state.requestState == RequestState.initial ||
                        state.requestState == RequestState.loading) &&
                    state.publishedPodcasts.isEmpty;

                final filteredPodcasts = state.publishedPodcasts.where((podcast) {
                  final matchesSearch = podcast.name.toLowerCase().contains(
                    _searchQuery.toLowerCase(),
                  );
                  final matchesCategory = _selectedCategory == null ||
                      podcast.genres.contains(_selectedCategory);
                  return matchesSearch && matchesCategory;
                }).toList();

                final seriesByCategory = <String, List<PodcastSeriesModel>>{};
                for (final item in filteredPodcasts) {
                  final categories =
                      item.genres.where((g) => g.isNotEmpty).toList();
                  if (categories.isEmpty) {
                    categories.add(ListeningCategory.podcasts.name);
                  }
                  for (final category in categories) {
                    seriesByCategory.putIfAbsent(category, () => []).add(item);
                  }
                }

                final categoryEntries = seriesByCategory.entries.toList();
                final showFeaturedAndQuick =
                    _searchQuery.isEmpty && _selectedCategory == null;

                return RefreshIndicator(
                  color: AppColors.primary2,
                  backgroundColor: HomePageTheme.surface,
                  onRefresh: () async => _loadData(clearMemory: true),
                  child: BlocBuilder<FavBloc, FavState>(
                    builder: (context, favState) {
                      return CustomScrollView(
                        key: const PageStorageKey('published_tab_scroll'),
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        slivers: [
                          SliverPersistentHeader(
                            pinned: true,
                            delegate: PublishedHeaderDelegate(
                              isDark:
                                  Theme.of(context).brightness ==
                                  Brightness.dark,
                              onSearchChanged: (val) =>
                                  setState(() => _searchQuery = val),
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 12, bottom: 8),
                              child: PublishedCategoryChips(
                                categories: allCategories,
                                selectedCategory: _selectedCategory,
                                onCategorySelected: (cat) =>
                                    setState(() => _selectedCategory = cat),
                              ),
                            ),
                          ),
                          if (isInitialLoading)
                            const SliverToBoxAdapter(
                              child: PublishedLoadingShimmer(),
                            )
                          else if (state.publishedPodcasts.isEmpty ||
                              filteredPodcasts.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: PublishedEmptyState(
                                onRetry: state.publishedPodcasts.isEmpty
                                    ? () => _loadData(clearMemory: true)
                                    : null,
                              ),
                            )
                          else ...[
                            if (showFeaturedAndQuick) ...[
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    8,
                                    16,
                                    12,
                                  ),
                                  child: HomeSectionHeader(
                                    title: AppTexts.popularNow,
                                  ),
                                ),
                              ),
                              SliverToBoxAdapter(
                                child: SizedBox(
                                  height: _featuredCardWidth / _cardAspect,
                                  child: ListView.separated(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    scrollDirection: Axis.horizontal,
                                    itemCount: min(
                                      state.publishedPodcasts.length,
                                      5,
                                    ),
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(width: 10),
                                    itemBuilder: (context, index) {
                                      final series =
                                          state.publishedPodcasts[index];
                                      return PublishedCoverCard(
                                        width: _featuredCardWidth,
                                        title: series.name,
                                        imageUrl: series.imageUrl,
                                        episodeCount: _playableEpisodeCount(
                                          series,
                                        ),
                                        avgRating: series.avgRating,
                                        badge: AppTexts.featured,
                                        series: series,
                                        onTap: () => _openChannelDetails(series),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ],
                            if (showFeaturedAndQuick &&
                                _quickListenItems.isNotEmpty) ...[
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    20,
                                    16,
                                    10,
                                  ),
                                  child: HomeSectionHeader(
                                    title: AppTexts.jumpBackIn,
                                  ),
                                ),
                              ),
                              SliverPadding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                sliver: SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final episode = _quickListenItems[index];
                                      return PublishedQuickListenTile(
                                        episode: episode,
                                        isFaved: favState.favListUUIDS.contains(
                                          episode.uuid,
                                        ),
                                        seriesEpisodes:
                                            _episodeToSeriesEpisodes[
                                                    episode.uuid] ??
                                                [episode],
                                        seriesName:
                                            _episodeToSeriesName[episode.uuid] ??
                                                AppTexts.podcast,
                                        onSelectNew: widget.onSelectNew,
                                      );
                                    },
                                    childCount: _quickListenItems.length,
                                  ),
                                ),
                              ),
                            ],
                            SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final entry = categoryEntries[index];
                                  return _PublishedCategorySection(
                                    title: publishedCategoryDisplayName(
                                      entry.key,
                                    ),
                                    podcasts: entry.value,
                                    cardWidth: _seriesCardWidth,
                                    cardAspect: _cardAspect,
                                    episodeCountFor: _playableEpisodeCount,
                                    onSeriesTap: _openChannelDetails,
                                  );
                                },
                                childCount: categoryEntries.length,
                              ),
                            ),
                          ],
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height: MediaQuery.paddingOf(context).bottom + 100,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),                                                                                                                         
    );
  }
}

class _PublishedCategorySection extends StatelessWidget {
  const _PublishedCategorySection({
    required this.title,
    required this.podcasts,
    required this.cardWidth,
    required this.cardAspect,
    required this.episodeCountFor,
    required this.onSeriesTap,
  });

  final String title;
  final List<PodcastSeriesModel> podcasts;
  final double cardWidth;
  final double cardAspect;
  final int Function(PodcastSeriesModel) episodeCountFor;
  final void Function(PodcastSeriesModel) onSeriesTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: HomeSectionHeader(title: title),
          ),
          SizedBox(
            height: cardWidth / cardAspect,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: podcasts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final series = podcasts[index];
                return PublishedCoverCard(
                  width: cardWidth,
                  title: series.name,
                  imageUrl: series.imageUrl,
                  episodeCount: episodeCountFor(series),
                  avgRating: series.avgRating,
                  series: series,
                  onTap: () => onSeriesTap(series),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
