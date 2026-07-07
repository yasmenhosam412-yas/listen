import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_by_genres.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/search_empty_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/search_header.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../data/models/popular_content_model.dart';

class CategoryBrowseScreen extends StatefulWidget {
  final ListeningCategory initialCategory;
  final String lang;
  final void Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;

  const CategoryBrowseScreen({
    super.key,
    required this.initialCategory,
    required this.lang,
    required this.onSelectNew,
  });

  @override
  State<CategoryBrowseScreen> createState() => _CategoryBrowseScreenState();
}

class _CategoryBrowseScreenState extends State<CategoryBrowseScreen>
    with SingleTickerProviderStateMixin {
  static const int _pageSize = 20;
  static final List<ListeningCategory> _categories = ListeningCategory.values;

  late final TabController _tabController;
  late final GetPodcastByGenres _getPodcastByGenres;

  final Map<ListeningCategory, List<PodcastSeriesModel>> _results = {};
  final Map<ListeningCategory, int> _page = {};
  final Map<ListeningCategory, bool> _hasMore = {};
  final Map<ListeningCategory, String?> _error = {};
  final Set<ListeningCategory> _loadingFirst = {};
  final Set<ListeningCategory> _loadingMore = {};

  @override
  void initState() {
    super.initState();
    _getPodcastByGenres = sl<GetPodcastByGenres>();
    final initialIndex = _categories.indexOf(widget.initialCategory);
    _tabController = TabController(
      length: _categories.length,
      vsync: this,
      initialIndex: initialIndex < 0 ? 0 : initialIndex,
    );
    _tabController.addListener(_onTabChanged);
    _fetch(_categories[_tabController.index]);
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    final category = _categories[_tabController.index];
    if (!_results.containsKey(category) && !_loadingFirst.contains(category)) {
      _fetch(category);
    }
  }

  Future<void> _fetch(ListeningCategory category, {bool loadMore = false}) async {
    if (loadMore) {
      if (_loadingMore.contains(category) || _hasMore[category] == false) return;
    } else {
      if (_loadingFirst.contains(category)) return;
    }

    final nextPage = loadMore ? (_page[category] ?? 1) + 1 : 1;

    setState(() {
      if (loadMore) {
        _loadingMore.add(category);
      } else {
        _loadingFirst.add(category);
        _error[category] = null;
      }
    });

    final response = await _getPodcastByGenres.call(
      category.genres,
      'ARABIC',
      page: nextPage,
      limitPerPage: _pageSize,
    );

    if (!mounted) return;

    response.fold(
      (failure) {
        setState(() {
          _loadingFirst.remove(category);
          _loadingMore.remove(category);
          if (!loadMore) _error[category] = failure.message;
        });
      },
      (data) {
        setState(() {
          _loadingFirst.remove(category);
          _loadingMore.remove(category);

          final existing = loadMore
              ? (_results[category] ?? <PodcastSeriesModel>[])
              : <PodcastSeriesModel>[];
          final seen = existing.map((e) => e.uuid).toSet();
          final merged = [...existing];
          for (final series in data.podcastSeries) {
            if (seen.add(series.uuid)) merged.add(series);
          }

          _results[category] = merged;
          _page[category] = nextPage;
          _hasMore[category] = data.podcastSeries.length >= _pageSize;
        });
      },
    );
  }

  void _onPodcastSelected(EpisodeModel episode, List<EpisodeModel> episodes) {
    final queueSource = episodes.any((e) => e.uuid == episode.uuid)
        ? episodes
        : <EpisodeModel>[episode, ...episodes];
    widget.onSelectNew(episode, Duration.zero, queueSource);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SearchHeader(
                subtitle: AppTexts.browseByCategory,
                onBack: () => Navigator.pop(context),
              ),
              _CategoryTabBar(
                controller: _tabController,
                categories: _categories,
              ),
              const SizedBox(height: 4),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: _categories.map((category) {
                    return _CategoryResultsView(
                      key: PageStorageKey(category),
                      results: _results[category] ?? const [],
                      isLoadingFirst: _loadingFirst.contains(category),
                      isLoadingMore: _loadingMore.contains(category),
                      hasMore: _hasMore[category] ?? false,
                      error: _error[category],
                      onLoadMore: () => _fetch(category, loadMore: true),
                      onRetry: () => _fetch(category),
                      onSelected: _onPodcastSelected,
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTabBar extends StatelessWidget {
  const _CategoryTabBar({
    required this.controller,
    required this.categories,
  });

  final TabController controller;
  final List<ListeningCategory> categories;

  @override
  Widget build(BuildContext context) {
    return TabBar(
      controller: controller,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      dividerColor: Colors.transparent,
      labelColor: AppColors.primary2,
      unselectedLabelColor: HomePageTheme.inkPrimary.withValues(alpha: 0.55),
      labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      unselectedLabelStyle:
          const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      indicatorColor: AppColors.primary2,
      indicatorSize: TabBarIndicatorSize.label,
      indicatorWeight: 3,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      tabs: categories
          .map(
            (category) => Tab(
              child: Text(
                category.arabicName,
                textDirection: TextDirection.rtl,
              ),
            ),
          )
          .toList(),
    );
  }
}

class _CategoryResultsView extends StatefulWidget {
  const _CategoryResultsView({
    super.key,
    required this.results,
    required this.isLoadingFirst,
    required this.isLoadingMore,
    required this.hasMore,
    required this.error,
    required this.onLoadMore,
    required this.onRetry,
    required this.onSelected,
  });

  final List<PodcastSeriesModel> results;
  final bool isLoadingFirst;
  final bool isLoadingMore;
  final bool hasMore;
  final String? error;
  final VoidCallback onLoadMore;
  final VoidCallback onRetry;
  final void Function(EpisodeModel, List<EpisodeModel>) onSelected;

  @override
  State<_CategoryResultsView> createState() => _CategoryResultsViewState();
}

class _CategoryResultsViewState extends State<_CategoryResultsView>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients ||
        !widget.hasMore ||
        widget.isLoadingMore ||
        widget.isLoadingFirst) {
      return;
    }
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      widget.onLoadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (widget.results.isEmpty && widget.error != null) {
      return _CategoryErrorState(
        message: widget.error!,
        onRetry: widget.onRetry,
      );
    }

    if (widget.results.isEmpty && !widget.isLoadingFirst) {
      return SearchEmptyState(
        icon: Icons.podcasts_rounded,
        message: AppTexts.noPodcastsFound,
        subtitle: AppTexts.tryAdjustingSearch,
      );
    }

    final showSkeleton = widget.isLoadingFirst && widget.results.isEmpty;

    return BlocBuilder<FavBloc, FavState>(
      builder: (context, favState) {
        return Skeletonizer(
          enabled: showSkeleton,
          child: GridView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            physics: const BouncingScrollPhysics(),
            itemCount: showSkeleton
                ? 6
                : widget.results.length + (widget.isLoadingMore ? 1 : 0),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (context, index) {
              if (!showSkeleton && index == widget.results.length) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(
                      color: AppColors.primary2,
                      strokeWidth: 2.5,
                    ),
                  ),
                );
              }

              final podcastSeries = showSkeleton
                  ? PodcastSeriesModel(
                      uuid: '',
                      name: AppTexts.loadingPodcastName,
                      description: '',
                      popularityRank: AppTexts.loadingPodcastRank,
                      imageUrl: '',
                      episodes: [],
                      genres: [],
                    )
                  : widget.results[index];

              final firstEpisode = podcastSeries.episodes.isNotEmpty
                  ? podcastSeries.episodes.first
                  : EpisodeModel(
                      uuid: podcastSeries.uuid,
                      title: podcastSeries.name,
                      description: podcastSeries.description,
                      mediaUrl: "",
                      imageUrl: podcastSeries.imageUrl,
                    );

              return PodcastGridItem(
                podcast: firstEpisode,
                allEpisodes: podcastSeries.episodes,
                podcastSeriesUuid: podcastSeries.uuid,
                onSelected: widget.onSelected,
                podcastSelected: null,
                favUUIDS: favState.favListUUIDS,
                podcastSeriesModel: podcastSeries,
              );
            },
          ),
        );
      },
    );
  }
}

class _CategoryErrorState extends StatelessWidget {
  const _CategoryErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 40,
              color: HomePageTheme.inkPrimary.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: HomePageTheme.inkPrimary,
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
      ),
    );
  }
}
