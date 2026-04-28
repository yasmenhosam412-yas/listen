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

    for (var ep in series.episodes) {
      if (ep.contentType != ContentType.rss &&
          !processedUuids.contains(ep.uuid)) {
        displayEpisodes.add(ep);
        processedUuids.add(ep.uuid);
      }
    }

    if (enrichedEpisodes == null) {
      for (var ep in series.episodes) {
        if (ep.contentType == ContentType.rss) {
          displayEpisodes.add(ep);
        }
      }
    }

    return displayEpisodes;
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
                  _fetchRssEpisodes(
                    rssEp.mediaUrl,
                    series.uuid,
                    ownerId: ownerId,
                  );
                }
              }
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
                final matchesCategory =
                    _selectedCategory == null ||
                    podcast.genres.contains(_selectedCategory);
                return matchesSearch && matchesCategory;
              }).toList();

              final Map<String, List<PodcastSeriesModel>> seriesByCategory = {};
              for (var item in filteredPodcasts) {
                final categories = item.genres.where((g) => g.isNotEmpty).toList();
                if (categories.isEmpty) {
                  categories.add(ListeningCategory.podcasts.name);
                }
                for (var category in categories) {
                  seriesByCategory.putIfAbsent(category, () => []).add(item);
                }
              }

              final categoryEntries = seriesByCategory.entries.toList();
              final showFeaturedAndQuick =
                  _searchQuery.isEmpty && _selectedCategory == null;

              return RefreshIndicator(
                onRefresh: () async => _loadData(clearMemory: true),
                backgroundColor: theme.colorScheme.surface,
                color: AppColors.primary2,
                child: BlocBuilder<FavBloc, FavState>(
                  builder: (context, favState) {
                    return CustomScrollView(
                      key: const PageStorageKey('published_tab_scroll'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(child: _buildHeader(context)),
                        SliverToBoxAdapter(
                          child: _CategoryFilterSection(
                            categories: allCategories,
                            selectedCategory: _selectedCategory,
                            onCategorySelected: (cat) =>
                                setState(() => _selectedCategory = cat),
                          ),
                        ),
                        if (isInitialLoading)
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(AppPadding.small),
                              child: GridShimmer(),
                            ),
                          )
                        else if (state.publishedPodcasts.isEmpty ||
                            filteredPodcasts.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _buildEmptyState(),
                          )
                        else ...[
                          if (showFeaturedAndQuick)
                            SliverToBoxAdapter(
                              child: _FeaturedSection(
                                podcasts: state.publishedPodcasts,
                                favUUIDS: favState.favListUUIDS,
                                getDisplayEpisodes: _getDisplayEpisodes,
                                onSelectNew: widget.onSelectNew,
                              ),
                            ),
                          if (showFeaturedAndQuick)
                            SliverToBoxAdapter(
                              child: _QuickListenSection(
                                items: _quickListenItems,
                                favUUIDS: favState.favListUUIDS,
                                episodeToSeriesEpisodes: _episodeToSeriesEpisodes,
                                episodeToSeriesName: _episodeToSeriesName,
                                onSelectNew: widget.onSelectNew,
                              ),
                            ),
                          SliverList(
                            delegate: SliverChildBuilderDelegate((context, index) {
                              final entry = categoryEntries[index];
                              return _CategoryRow(
                                categoryName: entry.key,
                                podcasts: entry.value,
                                favUUIDS: favState.favListUUIDS,
                                getDisplayEpisodes: _getDisplayEpisodes,
                                onSelectNew: widget.onSelectNew,
                              );
                            }, childCount: categoryEntries.length),
                          ),
                        ],
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: MediaQuery.of(context).padding.bottom + 100,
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
            style: isDark
                ? AppTextStyles.font14White
                : AppTextStyles.font16Black,
          ),
          const SizedBox(height: 8),
          Text(AppTexts.tryAdjustingSearch, style: AppTextStyles.font14Grey),
        ],
      ),
    );
  }
}

class _CategoryFilterSection extends StatelessWidget {
  final List<String> categories;
  final String? selectedCategory;
  final ValueChanged<String?> onCategorySelected;

  const _CategoryFilterSection({
    required this.categories,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  String _getCategoryDisplayName(String category) {
    for (var genre in Genre.values) {
      if (genre.name == category) return genre.displayName;
    }
    for (var listeningCat in ListeningCategory.values) {
      if (listeningCat.name == category) return listeningCat.displayName;
    }
    return category;
  }

  @override
  Widget build(BuildContext context) {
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
          final isSelected = selectedCategory == category;
          final name = isAll
              ? AppTexts.all
              : _getCategoryDisplayName(category!);

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: ChoiceChip(
              label: Text(name),
              selected: isSelected,
              onSelected: (val) => onCategorySelected(val ? category : null),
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
}

class _FeaturedSection extends StatelessWidget {
  final List<PodcastSeriesModel> podcasts;
  final List<String> favUUIDS;
  final List<EpisodeModel> Function(PodcastSeriesModel) getDisplayEpisodes;
  final Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;

  const _FeaturedSection({
    required this.podcasts,
    required this.favUUIDS,
    required this.getDisplayEpisodes,
    required this.onSelectNew,
  });

  @override
  Widget build(BuildContext context) {
    if (podcasts.isEmpty) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(title: AppTexts.popularNow),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: min(podcasts.length, 5),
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
                return _FeaturedCard(
                  featured: featured,
                  representative: representative,
                  isFaved: isFaved,
                  getDisplayEpisodes: getDisplayEpisodes,
                  onSelectNew: onSelectNew,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final PodcastSeriesModel featured;
  final EpisodeModel representative;
  final bool isFaved;
  final List<EpisodeModel> Function(PodcastSeriesModel) getDisplayEpisodes;
  final Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;

  const _FeaturedCard({
    required this.featured,
    required this.representative,
    required this.isFaved,
    required this.getDisplayEpisodes,
    required this.onSelectNew,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChannelDetailsScreen(
              series: featured.copyWith(episodes: getDisplayEpisodes(featured)),
              onSelectNew: onSelectNew,
              userId: (featured.userId?.isNotEmpty == true)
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
                      imageUrl: featured.imageUrl,
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const Center(
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      ),
                      errorWidget: (context, url, error) =>
                          const Icon(Icons.error, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FeaturedBadge(avgRating: featured.avgRating),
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
}

class _FeaturedBadge extends StatelessWidget {
  final double avgRating;

  const _FeaturedBadge({required this.avgRating});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            AppTexts.featured.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (avgRating > 0) ...[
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
                avgRating.toStringAsFixed(1),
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
    );
  }
}

class _QuickListenSection extends StatelessWidget {
  final List<EpisodeModel> items;
  final List<String> favUUIDS;
  final Map<String, List<EpisodeModel>> episodeToSeriesEpisodes;
  final Map<String, String> episodeToSeriesName;
  final Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;

  const _QuickListenSection({
    required this.items,
    required this.favUUIDS,
    required this.episodeToSeriesEpisodes,
    required this.episodeToSeriesName,
    required this.onSelectNew,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(title: AppTexts.jumpBackIn),
          const SizedBox(height: 8),
          ...items.map(
            (episode) => _QuickListenItem(
              episode: episode,
              isFaved: favUUIDS.contains(episode.uuid),
              seriesEpisodes:
                  episodeToSeriesEpisodes[episode.uuid] ?? [episode],
              seriesName: episodeToSeriesName[episode.uuid] ?? AppTexts.podcast,
              onSelectNew: onSelectNew,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickListenItem extends StatelessWidget {
  final EpisodeModel episode;
  final bool isFaved;
  final List<EpisodeModel> seriesEpisodes;
  final String seriesName;
  final Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;

  const _QuickListenItem({
    required this.episode,
    required this.isFaved,
    required this.seriesEpisodes,
    required this.seriesName,
    required this.onSelectNew,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isYoutube = episode.contentType == ContentType.youtube;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          final selectedEpisode = episode.copyWith(
            source: episode.contentType == ContentType.rss
                ? "RSS"
                : "Published",
          );
          if (isYoutube) {
            showDialog(
              context: context,
              builder: (context) =>
                  VideoOverlay(activeVideoEpisode: selectedEpisode),
            );
          } else {
            onSelectNew(selectedEpisode, Duration.zero, [
              for (final ep in seriesEpisodes)
                ep.copyWith(
                  source: ep.contentType == ContentType.rss
                      ? "RSS"
                      : "Published",
                ),
            ]);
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
                  placeholder: (context, url) => const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary2,
                      strokeWidth: 2,
                    ),
                  ),
                  errorWidget: (context, url, error) {
                    return Center(child: Icon(Icons.error_outline));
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
                    Text(
                      isYoutube
                          ? AppTexts.watchOnYoutube(seriesName)
                          : AppTexts.newRelease(seriesName),
                      style: AppTextStyles.font14Grey.copyWith(
                        fontSize: 11,
                        color: isYoutube ? Colors.red.shade800 : null,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
              const Icon(
                Icons.play_arrow_rounded,
                color: AppColors.primary2,
                size: 28,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final String categoryName;
  final List<PodcastSeriesModel> podcasts;
  final List<String> favUUIDS;
  final List<EpisodeModel> Function(PodcastSeriesModel) getDisplayEpisodes;
  final Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;

  const _CategoryRow({
    required this.categoryName,
    required this.podcasts,
    required this.favUUIDS,
    required this.getDisplayEpisodes,
    required this.onSelectNew,
  });

  String _getCategoryDisplayName(String category) {
    for (var genre in Genre.values) {
      if (genre.name == category) return genre.displayName;
    }
    for (var listeningCat in ListeningCategory.values) {
      if (listeningCat.name == category) return listeningCat.displayName;
    }
    return category;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _SectionHeader(title: _getCategoryDisplayName(categoryName)),
        ),
        SizedBox(
          height: 260,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: podcasts.length,
            clipBehavior: Clip.none,
            itemBuilder: (context, sIndex) => _PodcastCard(
              series: podcasts[sIndex],
              isFaved: favUUIDS.contains(podcasts[sIndex].uuid),
              getDisplayEpisodes: getDisplayEpisodes,
              onSelectNew: onSelectNew,
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _PodcastCard extends StatelessWidget {
  final PodcastSeriesModel series;
  final bool isFaved;
  final List<EpisodeModel> Function(PodcastSeriesModel) getDisplayEpisodes;
  final Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;

  const _PodcastCard({
    required this.series,
    required this.isFaved,
    required this.getDisplayEpisodes,
    required this.onSelectNew,
  });

  @override
  Widget build(BuildContext context) {
    final displayEpisodes = getDisplayEpisodes(series);
    final displaySeries = series.copyWith(episodes: displayEpisodes);
    final isDark = Theme.of(context).brightness == Brightness.dark;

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

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChannelDetailsScreen(
              series: displaySeries,
              onSelectNew: onSelectNew,
              userId: (displaySeries.userId?.isNotEmpty == true)
                  ? displaySeries.userId!
                  : displaySeries.uuid,
            ),
          ),
        );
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
                      placeholder: (context, url) => const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary2,
                          strokeWidth: 2,
                        ),
                      ),
                      errorWidget: (context, url, error) {
                        return Center(child: Icon(Icons.error_outline));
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
                  child: _GlassBadge(avgRating: displaySeries.avgRating),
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
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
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
}

class _GlassBadge extends StatelessWidget {
  final double avgRating;

  const _GlassBadge({required this.avgRating});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.black.withValues(alpha: 0.6)
            : Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.star_rounded, color: AppColors.amberTwo, size: 12),
          const SizedBox(width: 2),
          Text(
            avgRating.toStringAsFixed(1),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}
