import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/podcast_content.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/search_lang_row.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/popular_content_model.dart';
import '../controller/home_bloc.dart';
import '../controller/home_event.dart';
import '../controller/home_state.dart';

class PodcastHomePageAllCategories extends StatefulWidget {
  final Function(EpisodeModel, Duration) onSelectNew;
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

  Future<void> _loadSelectedLang() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        isEnglish = prefs.getBool("isEnglish") ?? false;
      });
      _fetchPodcasts();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _fetchPodcasts({int page = 1, bool isRefresh = false}) {
    if (_isFetchingMore) return;

    if (isRefresh) {
      _currentPage = 1;
      _hasMore = true;
      _episodesByGenre.clear();
      _allEpisodesBySeries.clear();
      _addedSeriesUUIDs.clear();
    }

    _isFetchingMore = true;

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
      if (_addedSeriesUUIDs.contains(series.uuid)) continue;
      if (series.episodes.isEmpty) continue;

      final firstEpisode = series.episodes.first;
      _addedSeriesUUIDs.add(series.uuid);
      _allEpisodesBySeries[firstEpisode.uuid] = series.episodes;

      for (final genreName in series.genres) {
        final genre = Genre.values.firstWhere(
          (g) => g.name == genreName,
          orElse: () => Genre.PODCASTSERIES_ARTS,
        );

        _episodesByGenre.putIfAbsent(genre, () => []);
        _episodesByGenre[genre]!.add(firstEpisode);
      }
    }
  }

  Future<void> _onPodcastSelected(EpisodeModel episode) async {
    final cache = PodcastProgressStore();
    final lastPosition = await cache.getProgress(episode.uuid);

    widget.onSelectNew(
      episode,
      lastPosition ?? Duration(seconds: 0, minutes: 0, hours: 0),
    );
  }

  @override
  Widget build(BuildContext context) {
   context.locale;
    return BlocConsumer<HomeBloc, HomeState>(
      listener: (context, state) {
        if (state.popularRequestState == RequestState.loaded) {
          final seriesList = state.popularContentModel?.podcastSeries ?? [];

          _processSeriesList(seriesList);
          _isFetchingMore = false;
        }

        if (state.popularRequestState == RequestState.error) {
          _isFetchingMore = false;
          _hasMore = false;
        }
      },
      builder: (context, state) {
        if (state.popularRequestState == RequestState.loading &&
            _episodesByGenre.isEmpty) {
          return const Center(child: GridShimmer());
        }

        if (_episodesByGenre.isEmpty) {
          return Center(child: Text(AppTexts.noPodcastsFound));
        }

        return BlocBuilder<FavBloc, FavState>(
          builder: (context, favState) {
            return SafeArea(
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  10,
                  10,
                  10,
                  100 + MediaQuery.of(context).padding.bottom,
                ),
                child: Column(
                  children: [
                    SearchLangRow(
                      isEnglish: isEnglish,
                      changeLang: _changeLanguage,
                      onSelectNew: widget.onSelectNew,
                    ),
                    const SizedBox(height: AppPadding.small),

                    ..._episodesByGenre.entries.map((entry) {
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
                            getAllEpisodesFor: (e) =>
                                _allEpisodesBySeries[e.uuid] ?? [e],
                          ),
                          const SizedBox(height: 24),
                        ],
                      );
                    }),

                    if (_isFetchingMore)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Lottie.asset(AppImages.loading),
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

  Future<void> saveSelectedLang() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool("isEnglish", isEnglish);
  }
}
