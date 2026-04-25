import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/global/rss_cache_manager.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';

import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_event.dart';
import '../../../user_fav_tab/presentation/controller/fav_state.dart';
import '../manager/publish_bloc.dart';
import '../manager/publish_event.dart';
import '../manager/publish_state.dart';
import '../widgets/video_overlay.dart';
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
  final Map<String, List<EpisodeModel>> _rssEpisodes = {};
  final Map<String, bool> _isLoadingRss = {};
  String _searchQuery = "";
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

    final List<EpisodeModel> allEpisodes = [];
    _episodeToSeriesEpisodes.clear();
    _episodeToSeriesName.clear();

    for (var series in podcasts) {
      final List<EpisodeModel> sourceEpisodes = _getDisplayEpisodes(series);

      for (var ep in sourceEpisodes) {
        if (ep.contentType == ContentType.rss) continue;
        if (ep.mediaUrl.isEmpty) continue;

        allEpisodes.add(ep);
        _episodeToSeriesEpisodes[ep.uuid] = sourceEpisodes;
        _episodeToSeriesName[ep.uuid] = series.name;
      }
    }

    if (allEpisodes.isEmpty) return;

    final random = Random();
    final shuffled = List<EpisodeModel>.from(allEpisodes)..shuffle(random);

    setState(() {
      _quickListenItems = shuffled.take(3).toList();
    });
  }

  List<EpisodeModel> _getDisplayEpisodes(PodcastSeriesModel series) {
    final enrichedEpisodes = _rssEpisodes[series.uuid];
    final List<EpisodeModel> displayEpisodes = [];
    final Set<String> processedUuids = {};

    if (enrichedEpisodes != null) {
      final Map<String, EpisodeModel> firestoreMap = {
        for (var e in series.episodes)
          if (e.contentType != ContentType.rss) e.uuid: e,
      };

      for (var ep in enrichedEpisodes) {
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
          ),
        );
      }
    }

    // 2. Add native episodes that weren't in the RSS feed
    for (var ep in series.episodes) {
      if (ep.contentType != ContentType.rss &&
          !processedUuids.contains(ep.uuid)) {
        displayEpisodes.add(ep);
        processedUuids.add(ep.uuid);
      }
    }

    // 3. If RSS isn't expanded yet, keep the RSS marker
    if (enrichedEpisodes == null) {
      for (var ep in series.episodes) {
        if (ep.contentType == ContentType.rss) {
          displayEpisodes.add(ep);
        }
      }
    }

    return displayEpisodes;
  }

  void _showVideoOverlay(EpisodeModel episode) {
    showDialog(
      context: context,
      builder: (context) => VideoOverlay(activeVideoEpisode: episode),
    );
  }

  Future<void> _fetchRssEpisodes(
    String url,
    String uuid, {
    required String ownerId,
  }) async {
    if (_rssEpisodes.containsKey(uuid)) return;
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
      return;
    }

    if (_isLoadingRss[uuid] ?? false) return;

    _isLoadingRss[uuid] = true;
    try {
      // Important: RSS episodes must carry the podcast owner's id so interactions
      // can be saved under `podcasts/{ownerId}/episodes_published/*`.
      final safeOwnerId = ownerId.isNotEmpty ? ownerId : uuid;
      List<EpisodeModel> baseEpisodes = await RssParser.parseRss(
        url,
        userId: safeOwnerId,
      );

      if (baseEpisodes.isEmpty) {
        if (mounted) setState(() => _isLoadingRss[uuid] = false);
        return;
      }

      if (baseEpisodes.isNotEmpty) {
        await RssCacheManager().cacheEpisodeModels(url, baseEpisodes);
      }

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
      debugPrint("Error fetching RSS episodes: $e");
      if (mounted) setState(() => _isLoadingRss[uuid] = false);
    }
  }

  String _getCategoryDisplayName(String category) {
    for (var genre in Genre.values) {
      if (genre.name == category) {
        return genre.displayName;
      }
    }

    for (var listeningCat in ListeningCategory.values) {
      if (listeningCat.name == category) {
        return listeningCat.displayName;
      }
    }

    return category;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: BlocListener<PublishBloc, PublishState>(
          listener: (context, state) {
            if (state.requestState == RequestState.loaded) {
              _generateQuickListen(state.publishedPodcasts);

              for (var series in state.publishedPodcasts) {
                final hasRss = series.episodes.any(
                  (e) => e.contentType == ContentType.rss,
                );
                if (hasRss) {
                  final rssEp = series.episodes.firstWhere(
                    (e) => e.contentType == ContentType.rss,
                  );
              final ownerId =
                  (series.userId != null && series.userId!.isNotEmpty)
                      ? series.userId!
                      : series.uuid;
              _fetchRssEpisodes(rssEp.mediaUrl, series.uuid, ownerId: ownerId);
                }
              }
            }
          },
          child: BlocBuilder<PublishBloc, PublishState>(
            builder: (context, state) {
              if (state.requestState == RequestState.loading &&
                  state.publishedPodcasts.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(AppPadding.small),
                  child: GridShimmer(),
                );
              }

              final filteredPodcasts = state.publishedPodcasts.where((podcast) {
                final matchesSearch = podcast.name.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                );
                final matchesCategory =
                    _selectedCategory == null ||
                    podcast.genres.contains(_selectedCategory);
                return matchesSearch && matchesCategory;
              }).toList();

              final Map<String, List<PodcastSeriesModel>> seriesByCategory = {};
              for (var item in filteredPodcasts) {
                final categories = item.genres
                    .where((g) => g.isNotEmpty)
                    .toList();
                if (categories.isEmpty) {
                  categories.add(ListeningCategory.podcasts.name);
                }
                for (var category in categories) {
                  seriesByCategory.putIfAbsent(category, () => []).add(item);
                }
              }

              final allCategories = state.publishedPodcasts
                  .expand((p) => p.genres)
                  .where((g) => g.isNotEmpty)
                  .toSet()
                  .toList();

              return Column(
                children: [
                  _buildHeader(context),
                  _buildCategoryFilter(context, allCategories),
                  Expanded(
                    child: state.publishedPodcasts.isEmpty
                        ? _buildEmptyState()
                        : RefreshIndicator(
                            onRefresh: () async => _loadData(clearMemory: true),
                            backgroundColor: theme.colorScheme.surface,
                            color: AppColors.primary2,
                            child: BlocBuilder<FavBloc, FavState>(
                              builder: (context, favState) {
                                return ListView(
                                  key: const PageStorageKey(
                                    'published_tab_list',
                                  ),
                                  padding: EdgeInsets.only(
                                    top: 12,
                                    bottom:
                                        MediaQuery.of(context).padding.bottom +
                                        100,
                                  ),
                                  children: [
                                    if (_searchQuery.isEmpty &&
                                        _selectedCategory == null) ...[
                                      _buildFeaturedSection(
                                        context,
                                        state.publishedPodcasts,
                                        favState.favListUUIDS,
                                      ),
                                      const SizedBox(height: 24),
                                      _buildQuickListenSection(
                                        context,
                                        favState.favListUUIDS,
                                      ),
                                    ],
                                    ...seriesByCategory.entries.map(
                                      (entry) => Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                            child: _buildSectionHeader(
                                              context,
                                              _getCategoryDisplayName(
                                                entry.key,
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            height: 260,
                                            child: ListView.builder(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 20,
                                                  ),
                                              scrollDirection: Axis.horizontal,
                                              itemCount: entry.value.length,
                                              clipBehavior: Clip.none,
                                              itemBuilder: (context, sIndex) =>
                                                  _buildPodcastCard(
                                                    context,
                                                    entry.value[sIndex],
                                                    favState.favListUUIDS,
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                        ],
                                      ),
                                    ),
                                  ],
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
      ),
    );
  }

  Widget _buildFeaturedSection(
    BuildContext context,
    List<PodcastSeriesModel> podcasts,
    List<String> favUUIDS,
  ) {
    if (podcasts.isEmpty) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(context, AppTexts.popularNow),
          const SizedBox(height: 12),

          SizedBox(
            height: 200,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: podcasts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final featured = podcasts[index];

                final isFaved = favUUIDS.contains(featured.uuid);

                final firstEpisode = featured.episodes.isNotEmpty
                    ? featured.episodes.first
                    : null;

                final representative = EpisodeModel(
                  uuid: featured.uuid,
                  title: featured.name,
                  description: featured.description,
                  mediaUrl: firstEpisode?.mediaUrl ?? "",
                  imageUrl: featured.imageUrl,
                  userId:
                      featured.userId ?? firstEpisode?.userId ?? featured.uuid,
                  rating: featured.rating ?? 0.0,
                  source: "Published",
                );

                return _buildFeaturedCard(featured, representative, isFaved);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedCard(
    PodcastSeriesModel featured,
    EpisodeModel representative,
    bool isFaved,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChannelDetailsScreen(
              series: featured.copyWith(
                episodes: _getDisplayEpisodes(featured),
              ),
              onSelectNew: widget.onSelectNew,
              userId:
                  (featured.userId != null && featured.userId!.isNotEmpty)
                      ? featured.userId!
                      : featured.uuid,
            ),
          ),
        );
      },
      child: Container(
        width: 280,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [
              AppColors.primary2,
              AppColors.primary2.withValues(alpha: 0.7),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              top: -20,
              child: Opacity(
                opacity: 0.2,
                child: const Icon(
                  Icons.podcasts_rounded,
                  size: 180,
                  color: Colors.white,
                ),
              ),
            ),

            // favorite button
            Positioned(
              top: 12,
              right: 12,
              child: GestureDetector(
                onTap: () {
                  context.read<FavBloc>().add(
                    ToggleFavEvent(
                      episode: representative,
                      podcastSerisec: featured.episodes,
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isFaved ? Icons.favorite : Icons.favorite_border,
                    color: isFaved ? Colors.red : Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CachedNetworkImage(
                      imageUrl: featured.imageUrl.isNotEmpty
                          ? featured.imageUrl
                          : "",
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      placeholder: (context, url) {
                        return Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary2,
                          ),
                        );
                      },
                      errorWidget: (context, url, error) {
                        return Center(child: Icon(Icons.error_outline));
                      },
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                AppTexts.featured.toUpperCase(),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (featured.avgRating > 0) ...[
                              const SizedBox(width: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star_rounded,
                                    color: AppColors.amberTwo,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    featured.avgRating.toStringAsFixed(1),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),

                        const SizedBox(height: 8),

                        Text(
                          featured.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          featured.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickListenSection(BuildContext context, List<String> favUUIDS) {
    if (_quickListenItems.isEmpty) return const SizedBox();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(context, AppTexts.jumpBackIn),
          ..._quickListenItems.map((episode) {
            final isFaved = favUUIDS.contains(episode.uuid);
            final seriesEpisodes =
                _episodeToSeriesEpisodes[episode.uuid] ?? [episode];
            final seriesName =
                _episodeToSeriesName[episode.uuid] ?? AppTexts.podcast;
            final isYoutube = episode.contentType == ContentType.youtube;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: () {
                  if (isYoutube) {
                    _showVideoOverlay(episode);
                  } else {
                    widget.onSelectNew(episode, Duration.zero, seriesEpisodes);
                  }
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Theme.of(context).dividerColor),
                    borderRadius: BorderRadius.circular(16),
                    color: Theme.of(context).colorScheme.surface,
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: episode.imageUrl,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorWidget: (context, url, error) {
                            return Center(child: Icon(Icons.error_outline));
                          },
                          placeholder: (context, url) {
                            return Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary2,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              episode.title,
                              style:
                                  (isDark
                                          ? AppTextStyles.font14White
                                          : AppTextStyles.font14Black)
                                      .copyWith(fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Row(
                              children: [
                                if (isYoutube)
                                  const Icon(
                                    Icons.play_circle_fill,
                                    color: Colors.red,
                                    size: 12,
                                  ),
                                if (isYoutube) const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    isYoutube
                                        ? AppTexts.watchOnYoutube(seriesName)
                                        : AppTexts.newRelease(seriesName),
                                    style: AppTextStyles.font14Grey.copyWith(
                                      fontSize: 11,
                                      color: isYoutube
                                          ? Colors.red.shade800
                                          : null,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isFaved
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: isFaved ? Colors.red : Colors.grey,
                          size: 22,
                        ),
                        onPressed: () {
                          context.read<FavBloc>().add(
                            ToggleFavEvent(
                              episode: episode,
                              podcastSerisec: seriesEpisodes,
                            ),
                          );
                        },
                      ),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: (isYoutube ? Colors.red : AppColors.primary2)
                              .withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isYoutube
                              ? Icons.video_library_rounded
                              : Icons.play_arrow_rounded,
                          color: isYoutube ? Colors.red : AppColors.primary2,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTexts.discover,
            style:
                (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black)
                    .copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              style: TextStyle(color: isDark ? Colors.white : Colors.black),
              decoration: InputDecoration(
                hintText: AppTexts.searchPodcasts,
                hintStyle: AppTextStyles.font14Grey,
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Colors.grey,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryFilter(BuildContext context, List<String> categories) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 50,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length + 1,
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final category = isAll ? null : categories[index - 1];
          final isSelected = _selectedCategory == category;
          final name = isAll
              ? AppTexts.all
              : _getCategoryDisplayName(category!);

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: ChoiceChip(
              label: Text(name),
              selected: isSelected,
              onSelected: (val) =>
                  setState(() => _selectedCategory = val ? category : null),
              selectedColor: AppColors.primary2,
              labelStyle: TextStyle(
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white70 : Colors.black87),
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
              backgroundColor: isDark
                  ? Colors.grey.shade900
                  : Colors.grey.shade100,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              side: BorderSide.none,
              showCheckmark: false,
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style:
                (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black)
                    .copyWith(fontWeight: FontWeight.bold, fontSize: 20),
          ),
          Icon(
            Icons.arrow_forward_ios_rounded,
            size: 14,
            color: Colors.grey.shade400,
          ),
        ],
      ),
    );
  }

  Widget _buildPodcastCard(
    BuildContext context,
    PodcastSeriesModel series,
    List<String> favUUIDS,
  ) {
    final displayEpisodes = _getDisplayEpisodes(series);
    final displaySeries = series.copyWith(episodes: displayEpisodes);

    final isFaved = favUUIDS.contains(series.uuid);

    final representative = EpisodeModel(
      uuid: series.uuid,
      title: series.name,
      description: series.description,
      mediaUrl: series.episodes.isNotEmpty
          ? series.episodes.first.mediaUrl
          : "",
      imageUrl: series.imageUrl,
      userId:
          series.userId ??
          (series.episodes.isNotEmpty
              ? series.episodes.first.userId
              : series.uuid),
      rating: series.rating ?? 0.0,
      source: "Published",
    );

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChannelDetailsScreen(
              series: displaySeries,
              onSelectNew: widget.onSelectNew,
              userId:
                  (displaySeries.userId != null && displaySeries.userId!.isNotEmpty)
                      ? displaySeries.userId!
                      : displaySeries.uuid,
            ),
          ),
        ).then((result) {
          if (result is PodcastSeriesModel) {
            setState(() => _rssEpisodes[result.uuid] = result.episodes);
          }
        });
      },
      child: Container(
        width: 150,
        margin: const EdgeInsets.only(right: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Hero(
                  tag: series.uuid,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: CachedNetworkImage(
                      imageUrl: series.imageUrl,
                      height: 150,
                      width: 150,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) {
                        return Center(child: Icon(Icons.error_outline));
                      },
                      placeholder: (context, url) {
                        return Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary2,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: GestureDetector(
                    onTap: () {
                      context.read<FavBloc>().add(
                        ToggleFavEvent(
                          episode: representative,
                          podcastSerisec: series.episodes,
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.3),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFaved
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isFaved ? Colors.red : Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: _buildGlassBadge(
                    context,
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: AppColors.amberTwo,
                          size: 12,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          displaySeries.avgRating.toStringAsFixed(1),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  left: 8,
                  child: Row(
                    children: [
                      if (series.episodes.any(
                        (e) => e.contentType == ContentType.youtube,
                      ))
                        _buildTypeIcon(
                          Icons.play_circle_fill,
                          Colors.red,
                          label: AppTexts.youtube,
                        ),
                      if (series.episodes.any(
                        (e) => e.contentType == ContentType.video,
                      ))
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: _buildTypeIcon(
                            Icons.videocam_rounded,
                            Colors.blue,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              series.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style:
                  (isDark
                          ? AppTextStyles.font14White
                          : AppTextStyles.font14Black)
                      .copyWith(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 2),
            Text(
              AppTexts.episodesCount(displayEpisodes.length),
              style: AppTextStyles.font14Grey.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassBadge(BuildContext context, Widget child) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.black.withValues(alpha: 0.6)
            : Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4),
        ],
      ),
      child: child,
    );
  }

  Widget _buildTypeIcon(IconData icon, Color color, {String? label}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: label != null ? 6 : 3,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withValues(alpha: 0.75) : Colors.white,
        borderRadius: label != null ? BorderRadius.circular(10) : null,
        shape: label != null ? BoxShape.rectangle : BoxShape.circle,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          if (label != null) ...[
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            AppTexts.noResultsFound,
            style: isDark ? AppTextStyles.font14White : AppTextStyles.font16Black,
          ),
          const SizedBox(height: 8),
          Text(AppTexts.tryAdjustingSearch, style: AppTextStyles.font14Grey),
        ],
      ),
    );
  }
}
