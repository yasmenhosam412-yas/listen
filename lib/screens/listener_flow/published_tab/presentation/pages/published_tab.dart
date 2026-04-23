import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/global/rss_cache_manager.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';

import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_event.dart';
import '../../../user_fav_tab/presentation/controller/fav_state.dart';
import '../manager/publish_bloc.dart';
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
      final List<EpisodeModel> sourceEpisodes =
          _rssEpisodes.containsKey(series.uuid)
          ? _rssEpisodes[series.uuid]!
          : series.episodes;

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

  void _showVideoOverlay(EpisodeModel episode) {
    showDialog(
      context: context,
      builder: (context) => VideoOverlay(activeVideoEpisode: episode),
    );
  }

  Future<void> _fetchRssEpisodes(String url, String uuid) async {
    // Check memory cache first
    if (_rssEpisodes.containsKey(uuid)) return;

    // Check disk cache via RssCacheManager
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

    // Only if not in cache, show loading and fetch
    if (_isLoadingRss[uuid] ?? false) return;

    _isLoadingRss[uuid] = true;
    try {
      List<EpisodeModel> baseEpisodes = await RssParser.parseRss(url);

      if (baseEpisodes.isEmpty) {
        if (mounted) setState(() => _isLoadingRss[uuid] = false);
        return;
      }

      final List<EpisodeModel> enrichedEpisodes = [];

      for (var ep in baseEpisodes) {
        try {
          final interactionDoc = await FirebaseFirestore.instance
              .collection("episode_interactions")
              .doc(ep.uuid)
              .get();

          if (interactionDoc.exists) {
            final data = interactionDoc.data()!;

            final revSnap = await interactionDoc.reference
                .collection("reviews")
                .limit(50)
                .get();

            final reviews = revSnap.docs
                .map((d) => ReviewModel.fromMap(d.data()))
                .toList();

            double rating = 0.0;
            if (data['rating'] != null) {
              rating = (data['rating'] as num).toDouble();
            } else if (reviews.isNotEmpty) {
              rating =
                  reviews.map((r) => r.rating).reduce((a, b) => a + b) /
                  reviews.length;
            }

            enrichedEpisodes.add(
              EpisodeModel(
                uuid: ep.uuid,
                title: ep.title,
                description: ep.description,
                mediaUrl: ep.mediaUrl,
                imageUrl: ep.imageUrl,
                userId: ep.userId,
                rating: rating,
                contentType: ep.contentType,
                source: ep.source,
                reviews: reviews,
                transcript: ep.transcript,
              ),
            );
          } else {
            enrichedEpisodes.add(ep);
          }
        } catch (e) {
          debugPrint("Error fetching interactions for ${ep.uuid}: $e");
          enrichedEpisodes.add(ep);
        }
      }

      // Cache enriched episodes
      if (enrichedEpisodes.isNotEmpty) {
        await RssCacheManager().cacheEpisodeModels(url, enrichedEpisodes);
      }

      if (mounted) {
        setState(() {
          _rssEpisodes[uuid] = enrichedEpisodes;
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
    return Scaffold(
      backgroundColor: Colors.white,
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
                  _fetchRssEpisodes(rssEp.mediaUrl, series.uuid);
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
                if (categories.isEmpty)
                  categories.add(ListeningCategory.podcasts.name);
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
                  _buildHeader(),
                  _buildCategoryFilter(allCategories),
                  Expanded(
                    child: state.publishedPodcasts.isEmpty
                        ? _buildEmptyState()
                        : RefreshIndicator(
                            onRefresh: () async => _loadData(clearMemory: true),
                            backgroundColor: Colors.white,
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
                                        state.publishedPodcasts,
                                        favState.favListUUIDS,
                                      ),
                                      const SizedBox(height: 24),
                                      _buildQuickListenSection(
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
    List<PodcastSeriesModel> podcasts,
    List<String> favUUIDS,
  ) {
    if (podcasts.isEmpty) return const SizedBox();
    final featured = podcasts.first;
    final isFaved = favUUIDS.contains(featured.uuid);

    final representative = EpisodeModel(
      uuid: featured.uuid,
      title: featured.name,
      description: featured.description,
      mediaUrl: featured.episodes.isNotEmpty
          ? featured.episodes.first.mediaUrl
          : "",
      imageUrl: featured.imageUrl,
      userId: featured.episodes.isNotEmpty
          ? featured.episodes.first.userId
          : featured.uuid,
      rating: featured.rating ?? 0.0,
      source: "Published",
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(AppTexts.editorsChoice),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChannelDetailsScreen(
                  series: featured,
                  onSelectNew: widget.onSelectNew,
                ),
              ),
            ),
            child: Container(
              height: 180,
              width: double.infinity,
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
                  const Positioned(
                    right: -20,
                    top: -20,
                    child: Opacity(
                      opacity: 0.2,
                      child: Icon(
                        Icons.podcasts_rounded,
                        size: 200,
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
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isFaved
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: isFaved ? Colors.red : Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: CachedNetworkImage(
                            imageUrl: featured.imageUrl,
                            width: 140,
                            height: 140,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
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
                                  AppTexts.featured,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                featured.name,
                                style: AppTextStyles.font16White.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                featured.description,
                                style: AppTextStyles.font14White.copyWith(
                                  fontSize: 12,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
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
          ),
        ],
      ),
    );
  }

  Widget _buildQuickListenSection(List<String> favUUIDS) {
    if (_quickListenItems.isEmpty) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(AppTexts.jumpBackIn),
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
                    border: Border.all(color: Colors.grey.shade200),
                    borderRadius: BorderRadius.circular(16),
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
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              episode.title,
                              style: AppTextStyles.font14Black.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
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

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTexts.discover,
            style: AppTextStyles.font16Black.copyWith(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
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

  Widget _buildCategoryFilter(List<String> categories) {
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
                color: isSelected ? Colors.white : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
              backgroundColor: Colors.grey.shade100,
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

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: AppTextStyles.font16Black.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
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

  Widget _buildPodcastCard(PodcastSeriesModel series, List<String> favUUIDS) {
    final hasRss = series.episodes.any((e) => e.contentType == ContentType.rss);
    if (hasRss) {
      final rssEp = series.episodes.firstWhere(
        (e) => e.contentType == ContentType.rss,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fetchRssEpisodes(rssEp.mediaUrl, series.uuid);
      });
    }

    final enrichedEpisodes = _rssEpisodes[series.uuid];
    List<EpisodeModel> displayEpisodes = List.from(series.episodes);
    if (hasRss && enrichedEpisodes != null) {
      displayEpisodes.removeWhere((e) => e.contentType == ContentType.rss);
      final rssUrls = enrichedEpisodes.map((e) => e.mediaUrl).toSet();
      displayEpisodes.removeWhere((e) => rssUrls.contains(e.mediaUrl));
      displayEpisodes.addAll(enrichedEpisodes);
    }

    final displaySeries = PodcastSeriesModel(
      uuid: series.uuid,
      name: series.name,
      description: series.description,
      imageUrl: series.imageUrl,
      genres: series.genres,
      episodes: displayEpisodes,
      rating: series.rating,
      popularityRank: series.popularityRank,
    );

    final isFaved = favUUIDS.contains(series.uuid);

    final representative = EpisodeModel(
      uuid: series.uuid,
      title: series.name,
      description: series.description,
      mediaUrl: series.episodes.isNotEmpty
          ? series.episodes.first.mediaUrl
          : "",
      imageUrl: series.imageUrl,
      userId: series.episodes.isNotEmpty
          ? series.episodes.first.userId
          : series.uuid,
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
              onSelectNew: widget.onSelectNew,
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
                      placeholder: (context, url) =>
                          Container(color: Colors.grey.shade200),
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
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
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
              style: AppTextStyles.font14Black.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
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

  Widget _buildGlassBadge(Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4),
        ],
      ),
      child: child,
    );
  }

  Widget _buildTypeIcon(IconData icon, Color color, {String? label}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: label != null ? 6 : 3,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(AppTexts.noResultsFound, style: AppTextStyles.font16Black),
          const SizedBox(height: 8),
          Text(AppTexts.tryAdjustingSearch, style: AppTextStyles.font14Grey),
        ],
      ),
    );
  }
}
