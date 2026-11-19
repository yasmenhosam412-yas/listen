import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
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
    this.reloadToken = 0,
  });

  final String lang;
  final List<String> favedCats;
  final void Function(EpisodeModel episode, List<EpisodeModel> queue)
      onSelected;
  final int reloadToken;

  @override
  State<HomeCategorySections> createState() => _HomeCategorySectionsState();
}

class _HomeCategorySectionsState extends State<HomeCategorySections> {
  static const int _pageSize = 10;
  static const int _prefetchCount = 1;

  late final GetPodcastByGenres _getPodcastByGenres;
  late List<ListeningCategory> _categories;

  final Map<ListeningCategory, List<PodcastSeriesModel>> _results = {};
  final Map<ListeningCategory, int> _pages = {};
  final Set<ListeningCategory> _loading = {};
  final Set<ListeningCategory> _loadingMore = {};
  final Set<ListeningCategory> _reachedMax = {};
  int _epoch = 0;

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
      _epoch++;
      _results.clear();
      _pages.clear();
      _loading.clear();
      _loadingMore.clear();
      _reachedMax.clear();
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

  Future<void> _fetch(ListeningCategory category, {bool more = false}) async {
    if (more) {
      if (_loading.contains(category) ||
          _loadingMore.contains(category) ||
          _reachedMax.contains(category)) {
        return;
      }
    } else if (_loading.contains(category) || _results.containsKey(category)) {
      return;
    }

    final epoch = _epoch;
    final page = more ? (_pages[category] ?? 1) + 1 : 1;
    if (mounted) {
      setState(() {
        if (more) {
          _loadingMore.add(category);
        } else {
          _loading.add(category);
        }
      });
    }

    final response = await _getPodcastByGenres.call(
      fetchGenresForCategory(category),
      widget.lang,
      page: page,
      limitPerPage: _pageSize,
    );
    if (!mounted || epoch != _epoch) return;

    response.fold(
      (_) {
        setState(() {
          _loading.remove(category);
          _loadingMore.remove(category);
          if (!more) _results[category] = const [];
        });
      },
      (data) {
        final incoming = data.podcastSeries
            .where((series) => series.uuid.trim().isNotEmpty)
            .toList();
        setState(() {
          _loading.remove(category);
          _loadingMore.remove(category);
          if (!more) {
            _results[category] = incoming;
          } else {
            final current = _results[category] ?? const <PodcastSeriesModel>[];
            final ids = current.map((series) => series.uuid).toSet();
            final merged = List<PodcastSeriesModel>.from(current);
            for (final series in incoming) {
              if (ids.add(series.uuid)) merged.add(series);
            }
            if (merged.length == current.length) {
              _reachedMax.add(category);
            }
            _results[category] = merged;
          }
          _pages[category] = page;
          if (incoming.isEmpty || incoming.length < _pageSize) {
            _reachedMax.add(category);
          }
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
            isLoadingMore: _loadingMore.contains(category),
            onSelected: widget.onSelected,
            onLoadMore: () => _fetch(category, more: true),
          );
        },
        childCount: _categories.length,
        addAutomaticKeepAlives: false,
      ),
    );
  }
}

class _CategoryRail extends StatefulWidget {
  static const double _cardWidth = 128;
  static const double _gap = 12;
  static const double _cardHeight = _cardWidth / 0.72;
  static const double _gridHeight = _cardHeight * 2 + _gap;

  const _CategoryRail({
    super.key,
    required this.category,
    required this.series,
    required this.isLoading,
    required this.isLoadingMore,
    required this.onSelected,
    required this.onLoadMore,
  });

  final ListeningCategory category;
  final List<PodcastSeriesModel> series;
  final bool isLoading;
  final bool isLoadingMore;
  final void Function(EpisodeModel episode, List<EpisodeModel> queue)
      onSelected;
  final VoidCallback onLoadMore;

  @override
  State<_CategoryRail> createState() => _CategoryRailState();
}

class _CategoryRailState extends State<_CategoryRail> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (widget.isLoading || widget.isLoadingMore) return;
    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) return;
    if (position.pixels < position.maxScrollExtent - 280) return;
    widget.onLoadMore();
  }

  @override
  Widget build(BuildContext context) {
    final series = widget.series;
    final columnCount = (series.length / 2).ceil();

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: HomeSectionHeader(title: widget.category.displayName),
          ),
          if (widget.isLoading)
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
              height: _CategoryRail._gridHeight,
              child: ListView.separated(
                key: PageStorageKey<String>(
                  'home_category_${widget.category.name}',
                ),
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                scrollCacheExtent: ScrollCacheExtent.pixels(240),
                addAutomaticKeepAlives: false,
                itemCount: columnCount + (widget.isLoadingMore ? 1 : 0),
                separatorBuilder: (_, __) =>
                    const SizedBox(width: _CategoryRail._gap),
                itemBuilder: (context, index) {
                  if (index >= columnCount) {
                    return const SizedBox(
                      width: 36,
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: AppColors.primary2,
                          ),
                        ),
                      ),
                    );
                  }

                  final top = series[index * 2];
                  final bottomIndex = index * 2 + 1;
                  final bottom = bottomIndex < series.length
                      ? series[bottomIndex]
                      : null;
                  return Column(
                    children: [
                      _cover(top),
                      const SizedBox(height: _CategoryRail._gap),
                      if (bottom != null)
                        _cover(bottom)
                      else
                        const SizedBox(
                          width: _CategoryRail._cardWidth,
                          height: _CategoryRail._cardHeight,
                        ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _cover(PodcastSeriesModel item) {
    return PublishedCoverCard(
      title: item.name.trim().isEmpty ? AppTexts.podcasts : item.name.trim(),
      imageUrl: coverUrlForSeries(item),
      itemKey: item.uuid,
      episodeCount: item.episodes.length,
      avgRating: item.avgRating,
      width: _CategoryRail._cardWidth,
      series: item,
      onTap: () {
        final episode = representativeEpisodeForSeries(item);
        widget.onSelected(episode, item.episodes);
      },
      onAllEpisodes: () {
        PodcastEpisodesSheet.show(
          context,
          seriesUuid: item.uuid,
          initialEpisodes: item.episodes,
          seriesCoverUrl: coverUrlForSeries(item),
          onSelected: widget.onSelected,
          series: item,
        );
      },
    );
  }
}

class _RailShimmerRow extends StatelessWidget {
  const _RailShimmerRow();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _CategoryRail._gridHeight,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(width: _CategoryRail._gap),
        itemBuilder: (_, __) => Column(
          children: [
            _placeholder(),
            const SizedBox(height: _CategoryRail._gap),
            _placeholder(),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: _CategoryRail._cardWidth,
      height: _CategoryRail._cardHeight,
      decoration: BoxDecoration(
        color: Colors.black12,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}
