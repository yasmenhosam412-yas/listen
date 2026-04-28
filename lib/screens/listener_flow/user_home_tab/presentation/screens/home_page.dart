import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/discover_banner.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/search_lang_row.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/popular_content_model.dart';
import '../controller/home_bloc.dart';
import '../controller/home_event.dart';
import '../controller/home_state.dart';

class PodcastHomePageAllCategories extends StatefulWidget {
  final Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;
  final List<String> favedCats;

  const PodcastHomePageAllCategories({
    super.key,
    required this.onSelectNew,
    required this.favedCats,
  });

  @override
  State<PodcastHomePageAllCategories> createState() =>
      _PodcastHomePageAllCategoriesState();
}

class _PodcastHomePageAllCategoriesState
    extends State<PodcastHomePageAllCategories>
    with AutomaticKeepAliveClientMixin {
  /// Must be the same for every page: Taddy (and most APIs) use
  /// offset ≈ (page - 1) * limitPerPage. Mixing 12 then 20 skips rows.
  static const int _popularPageSize = 12;

  bool isEnglish = false;
  final ScrollController _scrollController = ScrollController();

  int _lastRequestedPage = 0;
  bool _isCurrentlyFetching = false;
  bool _isLoadingMore = false;
  Timer? _scrollLoadDebounce;

  DateTime _lastRequestTime = DateTime.now().subtract(
    const Duration(seconds: 10),
  );

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadSelectedLang();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels < position.maxScrollExtent - 200) return;

    // Debounce: scroll notifications fire often; avoid hammering bloc / API near bottom.
    _scrollLoadDebounce?.cancel();
    _scrollLoadDebounce = Timer(const Duration(milliseconds: 200), () {
      if (!mounted || !_scrollController.hasClients) return;
      final pos = _scrollController.position;
      if (pos.pixels < pos.maxScrollExtent - 200) return;

      final state = context.read<HomeBloc>().state;
      if (state.popularRequestState == RequestState.loading) return;
      if (state.hasReachedMax) return;
      if (state.popularRequestState == RequestState.error) return;

      _loadMore(state.currentPage);
    });
  }

  Future<void> _loadSelectedLang() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        isEnglish = prefs.getBool("isEnglish") ?? false;
      });
      _fetchPodcasts(page: 1, isRefresh: true);
    }
  }

  @override
  void dispose() {
    _scrollLoadDebounce?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  List<Genre> _getSelectedGenres() {
    if (widget.favedCats.isEmpty) {
      return [
        Genre.PODCASTSERIES_ARTS,
        Genre.PODCASTSERIES_BUSINESS,
        Genre.PODCASTSERIES_COMEDY,
        Genre.PODCASTSERIES_EDUCATION,
        Genre.PODCASTSERIES_SOCIETY_AND_CULTURE,
        Genre.PODCASTSERIES_TECHNOLOGY,
        Genre.PODCASTSERIES_NEWS,
        Genre.PODCASTSERIES_SCIENCE,
      ];
    }

    final List<Genre> selected = [];
    for (var catName in widget.favedCats) {
      try {
        final category = ListeningCategory.values.firstWhere(
          (e) => e.name == catName,
        );
        selected.addAll(category.genres);
      } catch (_) {}
    }
    return selected.isEmpty ? Genre.values : selected.toSet().toList();
  }

  void _fetchPodcasts({int page = 1, bool isRefresh = false}) {
    if (_isCurrentlyFetching && !isRefresh) return;

    final now = DateTime.now();
    if (page > 1 &&
        now.difference(_lastRequestTime) < const Duration(seconds: 2) &&
        !isRefresh) {
      return;
    }

    if (page <= _lastRequestedPage && !isRefresh && page != 1) return;

    setState(() {
      _lastRequestedPage = page;
      _isCurrentlyFetching = true;
      _lastRequestTime = now;
    });

    context.read<HomeBloc>().add(
      GetPodcastPopular(
        category: _getSelectedGenres(),
        lang: _getLangCode(),
        page: page,
        limit: _popularPageSize,
      ),
    );
  }

  void _loadMore(int currentPage) {
    if (_isLoadingMore) return;
    _isLoadingMore = true;
    _fetchPodcasts(page: currentPage + 1);
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) setState(() => _isLoadingMore = false);
    });
  }

  /// If the list is shorter than the viewport, scroll never reaches "near bottom"
  /// — keep requesting pages until the chart ends or the list becomes scrollable.
  void _scheduleFillViewport() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<HomeBloc>().state;
      if (state.hasReachedMax || state.popularRequestState == RequestState.loading) {
        return;
      }
      if ((state.popularContentModel?.podcastSeries.length ?? 0) == 0) {
        return;
      }
      if (!_scrollController.hasClients) return;
      final maxExtent = _scrollController.position.maxScrollExtent;
      if (maxExtent > 80) return;

      _loadMore(state.currentPage);
    });
  }

  String _getLangCode() => isEnglish ? "ENGLISH" : "ARABIC";

  Future<void> _changeLanguage() async {
    setState(() {
      isEnglish = !isEnglish;
      _lastRequestedPage = 0;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool("isEnglish", isEnglish);
    _fetchPodcasts(page: 1, isRefresh: true);
  }

  // تحسين: قبول الحلقة المختارة بدلاً من أخذ الأولى دائماً
  void _onPodcastSelected(EpisodeModel episode, List<EpisodeModel> episodes) {
    widget.onSelectNew(episode, Duration.zero, episodes);
  }

  void _onSurpriseMe(List<PodcastSeriesModel> seriesList) {
    HapticFeedback.heavyImpact();
    if (seriesList.isNotEmpty) {
      final randomSeries = seriesList[Random().nextInt(seriesList.length)];
      if (randomSeries.episodes.isNotEmpty) {
         _onPodcastSelected(randomSeries.episodes.first, randomSeries.episodes);
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppTexts.magicChoice(randomSeries.name)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } else {
      _fetchPodcasts(page: 1, isRefresh: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return BlocConsumer<HomeBloc, HomeState>(
      listenWhen: (previous, current) =>
          previous.popularRequestState != current.popularRequestState ||
          previous.currentPage != current.currentPage ||
          previous.hasReachedMax != current.hasReachedMax ||
          previous.popularContentModel != current.popularContentModel,
      listener: (context, state) {
        if (state.popularRequestState != RequestState.loading) {
          _isCurrentlyFetching = false;

          if (state.popularRequestState == RequestState.error) {
            _lastRequestedPage = state.currentPage;
          }
        }
        if (state.popularRequestState == RequestState.loaded &&
            !state.hasReachedMax &&
            (state.popularContentModel?.podcastSeries.isNotEmpty ?? false)) {
          _scheduleFillViewport();
        }
      },
      buildWhen: (previous, current) =>
          previous.popularContentModel != current.popularContentModel ||
          previous.popularRequestState != current.popularRequestState ||
          previous.hasReachedMax != current.hasReachedMax ||
          previous.currentPage != current.currentPage,
      builder: (context, state) {
        final seriesList = state.popularContentModel?.podcastSeries ?? [];

        return RefreshIndicator(
          color: AppColors.primary2,
          onRefresh: () async {
            _fetchPodcasts(page: 1, isRefresh: true);
          },
          child: BlocBuilder<FavBloc, FavState>(
            buildWhen: (previous, current) =>
                previous.favListUUIDS != current.favListUUIDS,
            builder: (context, favState) {
              if (state.popularRequestState == RequestState.loading &&
                  seriesList.isEmpty) {
                return const GridShimmer();
              }

              return SafeArea(
                child: CustomScrollView(
                  controller: _scrollController,
                  cacheExtent: 50,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                      sliver: SliverToBoxAdapter(
                        child: SearchLangRow(
                          isEnglish: isEnglish,
                          changeLang: _changeLanguage,
                          onSelectNew: widget.onSelectNew,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: DiscoverBanner(
                          onSurprise: () {
                            _onSurpriseMe(seriesList);
                          },
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: AppPadding.small),
                    ),
                    if (seriesList.isEmpty &&
                        state.popularRequestState != RequestState.loading)
                      _buildEmptyState()
                    else
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                childAspectRatio: 0.7,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final series = seriesList[index];
                              final representative = EpisodeModel(
                                uuid: series.uuid,
                                title: series.name,
                                description: series.description,
                                mediaUrl: (series.episodes.isNotEmpty) ? series.episodes.first.mediaUrl : "",
                                imageUrl: series.imageUrl,
                                userId: series.userId ?? series.uuid,
                                rating: series.avgRating,
                              );

                              return PodcastGridItem(
                                key: ValueKey('popular_${series.uuid}'),
                                podcast: representative,
                                published: false,
                                allEpisodes: series.episodes,
                                podcastSeriesUuid: series.uuid,
                                podcastSelected: null,
                                favUUIDS: favState.favListUUIDS,
                                onSelected: (selectedEpisode) => _onPodcastSelected(selectedEpisode, series.episodes),
                                avgRating: series.avgRating > 0
                                    ? series.avgRating
                                    : null,
                                hideEpisodes: false,
                              );
                            },
                            childCount: seriesList.length,
                            addAutomaticKeepAlives: false,
                            addRepaintBoundaries: true,
                          ),
                        ),
                      ),

                    if (state.popularRequestState == RequestState.loading &&
                        seriesList.isNotEmpty)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(32.0),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary2,
                            ),
                          ),
                        ),
                      ),

                    if (state.popularRequestState == RequestState.error &&
                        seriesList.isNotEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Column(
                              children: [
                                Text(
                                  AppTexts.failedLoadMorePodcasts,
                                  style: AppTextStyles.font14Black.copyWith(
                                    color: Colors.redAccent,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ElevatedButton.icon(
                                  onPressed: () => _loadMore(state.currentPage),
                                  icon: const Icon(Icons.refresh),
                                  label: Text(AppTexts.tryAgain),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary2,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 100 + MediaQuery.paddingOf(context).bottom,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return SliverToBoxAdapter(
      child: Center(
        child: Container(
          height: MediaQuery.sizeOf(context).height * 0.35,
          padding: const EdgeInsets.all(AppPadding.medium),
          margin: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.primary2, width: 2),
            borderRadius: BorderRadius.circular(AppPadding.medium),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Text(
                AppTexts.noPodcastsFound,
                textAlign: TextAlign.center,
                style: AppTextStyles.font16White.copyWith(
                  color: AppColors.primary2,
                  fontSize: 20,
                ),
              ),
              CustomElevatedButton(
                text: AppTexts.reload,
                onPressed: () => _loadSelectedLang(),
                backgroundColor: AppColors.primary2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
