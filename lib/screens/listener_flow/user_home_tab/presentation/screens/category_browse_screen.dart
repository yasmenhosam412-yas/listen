import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_by_genres.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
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

class _CategoryBrowseScreenState extends State<CategoryBrowseScreen> {
  static const int _pageSize = 20;

  late final GetPodcastByGenres _getPodcastByGenres;

  List<PodcastSeriesModel> _results = const [];
  int _page = 0;
  bool _hasMore = true;
  String? _error;
  bool _loadingFirst = false;
  bool _loadingMore = false;

  ListeningCategory get _category => widget.initialCategory;

  @override
  void initState() {
    super.initState();
    _getPodcastByGenres = sl<GetPodcastByGenres>();
    _fetch();
  }

  Future<void> _fetch({bool loadMore = false}) async {
    if (loadMore) {
      if (_loadingMore || !_hasMore) return;
    } else {
      if (_loadingFirst) return;
    }

    final nextPage = loadMore ? _page + 1 : 1;

    setState(() {
      if (loadMore) {
        _loadingMore = true;
      } else {
        _loadingFirst = true;
        _error = null;
      }
    });

    final response = await _getPodcastByGenres.call(
      fetchGenresForCategory(_category),
      widget.lang,
      page: nextPage,
      limitPerPage: _pageSize,
    );

    if (!mounted) return;

    response.fold(
      (failure) {
        setState(() {
          _loadingFirst = false;
          _loadingMore = false;
          if (!loadMore) _error = failure.message;
        });
      },
      (data) {
        final incoming = <PodcastSeriesModel>[];
        final seen = {
          for (final series in (loadMore ? _results : const <PodcastSeriesModel>[]))
            series.uuid,
        };
        for (final series in data.podcastSeries) {
          if (series.uuid.trim().isEmpty) continue;
          if (!seriesBelongsToCategory(series, _category)) continue;
          if (!seen.add(series.uuid)) continue;
          incoming.add(series);
        }

        // API was already queried for this category's genres; keep those
        // results if tags are missing so the screen is not empty.
        if (incoming.isEmpty && data.podcastSeries.isNotEmpty) {
          for (final series in data.podcastSeries) {
            if (series.uuid.trim().isEmpty) continue;
            if (!seen.add(series.uuid)) continue;
            incoming.add(series);
          }
        }

        setState(() {
          _loadingFirst = false;
          _loadingMore = false;
          _results = loadMore ? [..._results, ...incoming] : incoming;
          _page = nextPage;
          _hasMore = data.podcastSeries.length >= _pageSize;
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
                title: _category.displayName,
                subtitle: AppTexts.browseByCategory,
                onBack: () => Navigator.pop(context),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: _CategoryResultsView(
                  results: _results,
                  isLoadingFirst: _loadingFirst,
                  isLoadingMore: _loadingMore,
                  hasMore: _hasMore,
                  error: _error,
                  onLoadMore: () => _fetch(loadMore: true),
                  onRetry: () => _fetch(),
                  onSelected: _onPodcastSelected,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryResultsView extends StatefulWidget {
  const _CategoryResultsView({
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

class _CategoryResultsViewState extends State<_CategoryResultsView> {
  final ScrollController _scrollController = ScrollController();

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
