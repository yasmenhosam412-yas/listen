import 'dart:async';

import 'package:flutter/material.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/published_cover_card.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_by_genres.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';

class HomeCategorySections extends StatefulWidget {
  const HomeCategorySections({
    super.key,
    required this.lang,
    required this.favedCats,
    required this.onSelected,
    required this.onSeeAll,
    this.reloadToken = 0,
  });

  final String lang;
  final List<String> favedCats;
  final void Function(EpisodeModel episode, List<EpisodeModel> queue)
      onSelected;
  final ValueChanged<ListeningCategory> onSeeAll;
  final int reloadToken;

  @override
  State<HomeCategorySections> createState() => _HomeCategorySectionsState();
}

class _HomeCategorySectionsState extends State<HomeCategorySections> {
  static const int _pageSize = 12;
  static const int _prefetchCount = 1;

  late final GetPodcastByGenres _getPodcastByGenres;
  late List<ListeningCategory> _categories;

  final Map<ListeningCategory, List<PodcastSeriesModel>> _results = {};
  final Set<ListeningCategory> _loading = {};

  @override
  void initState() {
    super.initState();
    _getPodcastByGenres = sl<GetPodcastByGenres>();
    _categories = homeCategoryOrder(widget.favedCats);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _prefetchVisible();
    });
  }

  @override
  void didUpdateWidget(HomeCategorySections oldWidget) {
    super.didUpdateWidget(oldWidget);
    final orderChanged =
        oldWidget.favedCats.join('|') != widget.favedCats.join('|');
    if (orderChanged) {
      _categories = homeCategoryOrder(widget.favedCats);
    }
    if (oldWidget.lang != widget.lang ||
        oldWidget.reloadToken != widget.reloadToken) {
      _results.clear();
      _loading.clear();
      _prefetchVisible();
      return;
    }
    if (orderChanged && mounted) setState(() {});
  }

  void _prefetchVisible() {
    for (final category in _categories.take(_prefetchCount)) {
      unawaited(_fetch(category));
    }
  }

  void _ensureLoaded(ListeningCategory category) {
    if (_results.containsKey(category) || _loading.contains(category)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_fetch(category));
    });
  }

  Future<void> _fetch(ListeningCategory category) async {
    if (_loading.contains(category) || _results.containsKey(category)) return;
    if (mounted) setState(() => _loading.add(category));

    final response = await _getPodcastByGenres.call(
      fetchGenresForCategory(category),
      widget.lang,
      page: 1,
      limitPerPage: _pageSize,
    );
    if (!mounted) return;

    response.fold(
      (_) {
        setState(() {
          _loading.remove(category);
          _results[category] = const [];
        });
      },
      (data) {
        setState(() {
          _loading.remove(category);
          _results[category] = data.podcastSeries
              .where((series) => series.uuid.trim().isNotEmpty)
              .toList();
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final category = _categories[index];
          _ensureLoaded(category);
          return _CategoryRail(
            key: ValueKey('home_cat_${category.name}'),
            category: category,
            series: _results[category] ?? const [],
            isLoading: _loading.contains(category) &&
                !_results.containsKey(category),
            onSelected: widget.onSelected,
            onSeeAll: () => widget.onSeeAll(category),
          );
        },
        childCount: _categories.length,
        addAutomaticKeepAlives: false,
      ),
    );
  }
}

class _CategoryRail extends StatelessWidget {
  const _CategoryRail({
    super.key,
    required this.category,
    required this.series,
    required this.isLoading,
    required this.onSelected,
    required this.onSeeAll,
  });

  final ListeningCategory category;
  final List<PodcastSeriesModel> series;
  final bool isLoading;
  final void Function(EpisodeModel episode, List<EpisodeModel> queue)
      onSelected;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 10),
            child: HomeSectionHeader(
              title: category.displayName,
              onSeeAll: onSeeAll,
            ),
          ),
          if (isLoading)
            const _RailShimmerRow()
          else if (series.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                AppTexts.noPodcasts,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: HomePageTheme.inkMuted,
                ),
              ),
            )
          else
            SizedBox(
              height: 196,
              child: ListView.separated(
                key: PageStorageKey<String>('home_category_${category.name}'),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                cacheExtent: 120,
                addAutomaticKeepAlives: false,
                itemCount: series.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = series[index];
                  return PublishedCoverCard(
                    title: item.name.trim().isEmpty
                        ? AppTexts.podcasts
                        : item.name.trim(),
                    imageUrl: coverUrlForSeries(item),
                    itemKey: item.uuid,
                    episodeCount: item.episodes.length,
                    avgRating: item.avgRating,
                    width: 128,
                    series: item,
                    onTap: () {
                      final episode = representativeEpisodeForSeries(item);
                      onSelected(episode, item.episodes);
                    },
                    onAllEpisodes: () {
                      PodcastEpisodesSheet.show(
                        context,
                        seriesUuid: item.uuid,
                        initialEpisodes: item.episodes,
                        seriesCoverUrl: coverUrlForSeries(item),
                        onSelected: onSelected,
                        series: item,
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _RailShimmerRow extends StatelessWidget {
  const _RailShimmerRow();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 196,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, __) => Container(
          width: 128,
          decoration: BoxDecoration(
            color: Colors.black12,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
