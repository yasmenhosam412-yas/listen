import 'dart:async';
import 'package:flutter/material.dart';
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
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/podcast_content.dart';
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

  final Map<Genre, List<EpisodeModel>> _episodesByGenre = {};
  final Map<String, List<EpisodeModel>> _allEpisodesBySeries = {};
  final Set<String> _addedSeriesUUIDs = {};

  @override
  void initState() {
    super.initState();
    _loadSelectedLang();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 300 &&
          !_isFetchingMore &&
          _hasMore) {
        _loadMore();
      }
    });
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
        _episodesByGenre.clear();
        _allEpisodesBySeries.clear();
        _addedSeriesUUIDs.clear();
      });
    }

    setState(() => _isFetchingMore = true);

    context.read<HomeBloc>().add(
      GetPodcastPopular(
        category: Genre.values,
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

  void _processSeriesList(List<PodcastSeriesModel> seriesList) {
    if (seriesList.length < _limit) {
      _hasMore = false;
    }

    for (final series in seriesList) {
      if (series.episodes.isEmpty) continue;

      final firstEpisode = series.episodes.first;

      final representative = EpisodeModel(
        uuid: series.uuid,
        title: series.name,
        description: series.description,
        mediaUrl: firstEpisode.mediaUrl,
        imageUrl: series.imageUrl,
        userId: firstEpisode.userId ?? series.uuid,
        rating: series.avgRating,
      );

      _allEpisodesBySeries[series.uuid] = series.episodes;
      _allEpisodesBySeries[representative.uuid] = series.episodes;

      if (_addedSeriesUUIDs.contains(series.uuid)) continue;

      _addedSeriesUUIDs.add(series.uuid);

      for (final genreName in series.genres) {
        final genre = Genre.values.firstWhere(
          (g) => g.name == genreName,
          orElse: () => Genre.PODCASTSERIES_ARTS,
        );

        _episodesByGenre.putIfAbsent(genre, () => []);
        _episodesByGenre[genre]!.add(representative);
      }
    }
  }

  void _onPodcastSelected(EpisodeModel episode) {
    widget.onSelectNew(
      episode,
      Duration.zero,
      _allEpisodesBySeries[episode.uuid] ?? [episode],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HomeBloc, HomeState>(
      listener: (context, state) {
        if (state.popularRequestState == RequestState.loaded) {
          final seriesList = state.popularContentModel?.podcastSeries ?? [];
          setState(() {
            _processSeriesList(seriesList);
            _isFetchingMore = false;
          });
        }
        if (state.popularRequestState == RequestState.error) {
          setState(() {
            _isFetchingMore = false;
            _hasMore = false;
          });
        }
      },
      builder: (context, state) {
        if (state.popularRequestState == RequestState.loading && _episodesByGenre.isEmpty) {
          return const Center(child: GridShimmer());
        }

        if (_episodesByGenre.isEmpty) {
          return Center(
            child: Container(
              height: MediaQuery.sizeOf(context).height * 0.35,
              width: MediaQuery.sizeOf(context).height * 0.35,
              padding: const EdgeInsets.all(AppPadding.medium),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.primary2, width: 4),
                borderRadius: BorderRadius.circular(AppPadding.small),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Text(
                    AppTexts.noPodcastsFound,
                    style: AppTextStyles.font16White.copyWith(
                      color: AppColors.primary2,
                      fontSize: 22,
                    ),
                  ),
                  CustomElevatedButton(
                    text: AppTexts.reload,
                    onPressed: () => _loadSelectedLang(isRefresh: true),
                    backgroundColor: AppColors.primary2,
                  ),
                ],
              ),
            ),
          );
        }

        final genreEntries = _episodesByGenre.entries.toList();

        return BlocBuilder<FavBloc, FavState>(
          builder: (context, favState) {
            return SafeArea(
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                cacheExtent: 1500,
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
                  const SliverToBoxAdapter(child: SizedBox(height: AppPadding.small)),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final entry = genreEntries[index];
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.key.displayName,
                                style: AppTextStyles.font16Black.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              PodcastContentSingle(
                                episodes: entry.value,
                                onSelected: _onPodcastSelected,
                                favUUIDS: favState.favListUUIDS,
                                getAllEpisodesFor: (e) => _allEpisodesBySeries[e.uuid] ?? [e],
                                getSeriesUuidFor: (e) => e.uuid,
                                isPublished: false,
                                podcastSeriesModel: null,
                              ),
                              const SizedBox(height: 24),
                            ],
                          );
                        },
                        childCount: genreEntries.length,
                      ),
                    ),
                  ),
                  if (_isFetchingMore)
                    const SliverPadding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      sliver: SliverToBoxAdapter(
                        child: Center(
                          child: CircularProgressIndicator(color: AppColors.primary2),
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: SizedBox(height: 100 + MediaQuery.paddingOf(context).bottom),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> saveSelectedLang() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool("isEnglish", isEnglish);
  }
}
