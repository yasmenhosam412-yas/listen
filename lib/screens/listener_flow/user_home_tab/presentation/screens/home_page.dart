import 'dart:async';
import 'dart:math';
import 'package:easy_localization/easy_localization.dart';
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
    extends State<PodcastHomePageAllCategories> {
  bool isEnglish = false;

  final ScrollController _scrollController = ScrollController();

  int _currentPage = 1;
  final int _limit = 20;
  bool _isFetchingMore = false;
  bool _hasMore = true;

  final List<EpisodeModel> _allPodcasts = [];
  final Map<String, List<EpisodeModel>> _allEpisodesBySeries = {};
  final Set<String> _addedSeriesUUIDs = {};

  bool _isScrolling = false;
  List<PodcastSeriesModel>? _pendingSeriesList;
  bool? _pendingHasReachedMax;

  bool _pickRandomDiscovery = false;

  @override
  void initState() {
    super.initState();
    _loadSelectedLang();

    _scrollController.addListener(_scrollListener);
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 400 &&
        !_isFetchingMore &&
        _hasMore &&
        !_isScrolling) {
      _loadMore();
    }
  }

  Future<void> _loadSelectedLang({bool isRefresh = false}) async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        isEnglish = prefs.getBool("isEnglish") ?? false;
      });
      _fetchPodcasts(isRefresh: isRefresh);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _fetchPodcasts({int page = 1, bool isRefresh = false}) {
    if (_isFetchingMore && !isRefresh) return;

    if (isRefresh) {
      setState(() {
        _currentPage = 1;
        _hasMore = true;
        _allPodcasts.clear();
        _allEpisodesBySeries.clear();
        _addedSeriesUUIDs.clear();
        _pendingSeriesList = null;
        _pendingHasReachedMax = null;
      });
    }

    setState(() => _isFetchingMore = true);

    context.read<HomeBloc>().add(
      GetPodcastPopular(
        category: Genre.values, // Search all genres for wide discovery
        lang: _getLangCode(),
        page: page,
        limit: _limit,
      ),
    );
  }

  void _loadMore() {
    if (!_hasMore || _isFetchingMore) return;
    _currentPage++;
    _fetchPodcasts(page: _currentPage);
  }

  String _getLangCode() => isEnglish ? "ENGLISH" : "ARABIC";

  Future<void> _changeLanguage() async {
    setState(() => isEnglish = !isEnglish);
    await saveSelectedLang();
    _fetchPodcasts(isRefresh: true);
  }

  void _processSeriesList(
    List<PodcastSeriesModel> seriesList,
    bool hasReachedMax,
  ) {
    _hasMore = !hasReachedMax;

    for (final series in seriesList) {
      if (series.episodes.isEmpty) continue;
      if (_addedSeriesUUIDs.contains(series.uuid)) continue;

      final firstEpisode = series.episodes.first;

      final representative = EpisodeModel(
        uuid: series.uuid,
        title: series.name,
        description: series.description,
        mediaUrl: "",
        imageUrl: series.imageUrl,
        userId: firstEpisode.userId ?? series.uuid,
        rating: series.avgRating,
      );

      _allEpisodesBySeries[series.uuid] = series.episodes;
      _addedSeriesUUIDs.add(series.uuid);
      _allPodcasts.add(representative);
    }
  }

  void _onPodcastSelected(EpisodeModel episode) {
    final episodes = _allEpisodesBySeries[episode.uuid];
    if (episodes != null && episodes.isNotEmpty) {
      widget.onSelectNew(episodes.first, Duration.zero, episodes);
    } else {
      widget.onSelectNew(episode, Duration.zero, [episode]);
    }
  }

  void _onSurpriseMe() {
    HapticFeedback.heavyImpact();
    if (_allPodcasts.isNotEmpty) {
      final randomIndex = Random().nextInt(_allPodcasts.length);
      final randomPodcast = _allPodcasts[randomIndex];
      _onPodcastSelected(randomPodcast);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("✨ Magic Choice: ${randomPodcast.title}"),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } else {
      setState(() => _pickRandomDiscovery = true);
      _fetchPodcasts(isRefresh: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    context.locale;
    return BlocConsumer<HomeBloc, HomeState>(
      listener: (context, state) {
        if (state.popularRequestState == RequestState.loaded) {
          final seriesList = state.popularContentModel?.podcastSeries ?? [];
          final reachedMax = state.hasReachedMax;

          if (_isScrolling) {
            _pendingSeriesList = seriesList;
            _pendingHasReachedMax = reachedMax;
          } else {
            setState(() {
              _processSeriesList(seriesList, reachedMax);
              _isFetchingMore = false;
            });

            if (_pickRandomDiscovery && seriesList.isNotEmpty) {
              _pickRandomDiscovery = false;
              final bestSeries =
                  seriesList[Random().nextInt(seriesList.length)];
              final firstEpisode = bestSeries.episodes.first;

              widget.onSelectNew(
                firstEpisode,
                Duration.zero,
                bestSeries.episodes,
              );

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("✨ Discovery Match: ${bestSeries.name}"),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColors.primary2,
                  duration: const Duration(seconds: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            }
          }
        }
        if (state.popularRequestState == RequestState.error) {
          setState(() {
            _isFetchingMore = false;
            _hasMore = false;
          });
        }
      },
      builder: (context, state) {
        if (state.popularRequestState == RequestState.loading &&
            _allPodcasts.isEmpty) {
          return Center(child: GridShimmer());
        }

        return BlocBuilder<FavBloc, FavState>(
          builder: (context, favState) {
            return SafeArea(
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification is ScrollStartNotification) {
                    _isScrolling = true;
                  } else if (notification is ScrollEndNotification) {
                    _isScrolling = false;
                    if (_pendingSeriesList != null) {
                      setState(() {
                        _processSeriesList(
                          _pendingSeriesList!,
                          _pendingHasReachedMax ?? false,
                        );
                        _isFetchingMore = false;
                        _pendingSeriesList = null;
                        _pendingHasReachedMax = null;
                      });
                    } else if (_isFetchingMore &&
                        state.popularRequestState == RequestState.loaded) {
                      setState(() => _isFetchingMore = false);
                    }
                    _scrollListener();
                  }
                  return false;
                },
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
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
                    // Enjoyable Entertainment Feature: Mystery Discovery Banner
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: _buildDiscoveryBanner(),
                      ),
                    ),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: AppPadding.small),
                    ),
                    if (_allPodcasts.isEmpty &&
                        state.popularRequestState != RequestState.loading)
                      SliverToBoxAdapter(
                        child: Center(
                          child: Container(
                            height: MediaQuery.sizeOf(context).height * 0.35,
                            width: MediaQuery.sizeOf(context).height * 0.35,
                            padding: const EdgeInsets.all(AppPadding.medium),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: AppColors.primary2,
                                width: 4,
                              ),
                              borderRadius: BorderRadius.circular(
                                AppPadding.small,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                Text(
                                  AppTexts.noPodcastsFound,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.font16White.copyWith(
                                    color: AppColors.primary2,
                                    fontSize: 22,
                                  ),
                                ),
                                CustomElevatedButton(
                                  text: AppTexts.reload,
                                  onPressed: () =>
                                      _loadSelectedLang(isRefresh: true),
                                  backgroundColor: AppColors.primary2,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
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
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final episode = _allPodcasts[index];
                            return PodcastGridItem(
                              podcast: episode,
                              published: false,
                              allEpisodes:
                                  _allEpisodesBySeries[episode.uuid] ??
                                  [episode],
                              podcastSeriesUuid: episode.uuid,
                              podcastSelected: null,
                              favUUIDS: favState.favListUUIDS,
                              onSelected: _onPodcastSelected,
                              avgRating: episode.rating > 0
                                  ? episode.rating
                                  : null,
                              hideEpisodes: false,
                            );
                          }, childCount: _allPodcasts.length),
                        ),
                      ),
                    if (_isFetchingMore)
                      const SliverPadding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        sliver: SliverToBoxAdapter(
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary2,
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
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDiscoveryBanner() {
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.24,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.primary2.withOpacity(0.8),
            const Color(0xFF6A11CB),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: -30,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              left: 24,
              top: 24,
              bottom: 24,
              right: 140,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      AppTexts.featured,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppTexts.mystery_discovery,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppTexts.discovery_desc,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 20,
              bottom: 0,
              top: 0,
              child: Center(
                child: GestureDetector(
                  onTap: _onSurpriseMe,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 15,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: AppColors.primary,
                      size: 44,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> saveSelectedLang() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool("isEnglish", isEnglish);
  }
}
