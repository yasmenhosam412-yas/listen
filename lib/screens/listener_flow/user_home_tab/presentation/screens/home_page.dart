import 'dart:async';
import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/toasts.dart';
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
import '../../domain/entity/last_listen.dart';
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

  bool _playTransitionInFlight = false;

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

  void _scheduleFillViewport() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<HomeBloc>().state;
      if (state.hasReachedMax ||
          state.popularRequestState == RequestState.loading) {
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

  EpisodeModel? _resolvePlayableEpisode(
    EpisodeModel preferred,
    List<EpisodeModel> episodes,
  ) {
    if (preferred.hasPlayableMedia) return preferred;
    for (final e in episodes) {
      if (e.hasPlayableMedia) return e;
    }
    return null;
  }

  List<EpisodeModel> _orderedPlayableQueue(
    EpisodeModel selected,
    List<EpisodeModel> episodes,
  ) {
    final playable = episodes.where((e) => e.hasPlayableMedia).toList();
    if (playable.isEmpty) return const [];
    final i = playable.indexWhere((e) => e.uuid == selected.uuid);
    if (i <= 0) return playable;
    return [...playable.sublist(i), ...playable.sublist(0, i)];
  }

  /// Prefer a playable episode and a queue the player can actually advance through.
  void _onPodcastSelected(EpisodeModel episode, List<EpisodeModel> episodes) {
    if (_playTransitionInFlight) return;

    final queueSource = episodes.any((e) => e.uuid == episode.uuid)
        ? episodes
        : <EpisodeModel>[episode, ...episodes];

    final resolved = _resolvePlayableEpisode(episode, queueSource);
    if (resolved == null) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }
    final queue = _orderedPlayableQueue(resolved, queueSource);
    if (queue.isEmpty) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }

    _playTransitionInFlight = true;
    HapticFeedback.lightImpact();
    widget.onSelectNew(resolved, Duration.zero, queue);
    Future<void>.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _playTransitionInFlight = false;
    });
  }

  String _plainEpisodeTitle(String raw) =>
      raw.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ').trim();

  Future<void> _onContinueListeningResume(LastListenEntity last) async {
    if (_playTransitionInFlight) return;

    final episode = last.episodeModel;
    if (!episode.hasPlayableMedia) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }

    final local = await PodcastProgressStore().getProgress(episode.uuid);
    final remote = last.position;
    final seconds = (local != null && local.inSeconds > remote.inSeconds)
        ? local.inSeconds
        : remote.inSeconds;

    if (!mounted) return;

    final resolved = _resolvePlayableEpisode(episode, [episode]);
    if (resolved == null) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }
    final queue = _orderedPlayableQueue(resolved, [episode]);
    if (queue.isEmpty) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }

    _playTransitionInFlight = true;
    HapticFeedback.lightImpact();
    widget.onSelectNew(resolved, Duration(seconds: seconds), queue);
    Future<void>.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _playTransitionInFlight = false;
    });
  }

  Widget? _continueListeningCard(HomeState homeState) {
    final last = homeState.lastListenEntity;
    if (homeState.lastListenState != RequestState.loaded ||
        last == null ||
        !last.episodeModel.hasPlayableMedia) {
      return null;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ep = last.episodeModel;
    final title = _plainEpisodeTitle(ep.title);
    final ink = isDark ? Colors.white : Colors.black87;
    final muted = isDark ? Colors.white60 : Colors.black54;
    final tileBg = isDark ? const Color(0xFF141414) : const Color(0xFFFFFFFF);
    final border = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.black.withValues(alpha: 0.06);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _onContinueListeningResume(last),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: tileBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: ep.imageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: ep.imageUrl,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => ColoredBox(
                            color: isDark
                                ? const Color(0xFF222222)
                                : const Color(0xFFE8E8E8),
                            child: Icon(Icons.mic_none_rounded, color: muted),
                          ),
                        )
                      : ColoredBox(
                          color: isDark
                              ? const Color(0xFF222222)
                              : const Color(0xFFE8E8E8),
                          child: Icon(Icons.mic_none_rounded, color: muted),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppTexts.continueListening,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title.isEmpty ? ep.title : title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.play_circle_fill_rounded,
                size: 44,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onSurpriseMe(List<PodcastSeriesModel> seriesList) {
    HapticFeedback.heavyImpact();
    if (seriesList.isEmpty) {
      _fetchPodcasts(page: 1, isRefresh: true);
      return;
    }

    final withPlayable = seriesList
        .where((s) => s.episodes.any((e) => e.hasPlayableMedia))
        .toList();
    if (withPlayable.isEmpty) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }

    final randomSeries = withPlayable[Random().nextInt(withPlayable.length)];
    final firstPlayable = randomSeries.episodes.firstWhere(
      (e) => e.hasPlayableMedia,
    );
    _onPodcastSelected(firstPlayable, randomSeries.episodes);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppTexts.magicChoice(randomSeries.name)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return BlocConsumer<HomeBloc, HomeState>(
      listenWhen: (previous, current) =>
          previous.popularRequestState != current.popularRequestState ||
          previous.currentPage != current.currentPage ||
          previous.hasReachedMax != current.hasReachedMax ||
          previous.popularContentModel != current.popularContentModel ||
          previous.lastListenEntity != current.lastListenEntity ||
          previous.lastListenState != current.lastListenState,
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
          previous.currentPage != current.currentPage ||
          previous.lastListenEntity != current.lastListenEntity ||
          previous.lastListenState != current.lastListenState,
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

              final continueCard = _continueListeningCard(state);
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final pageBg = isDark ? const Color(0xFF0A0A0A) : Colors.white;
              final divider = isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.08);

              return ColoredBox(
                color: pageBg,
                child: SafeArea(
                  child: CustomScrollView(
                    controller: _scrollController,
                    cacheExtent: 50,
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                          child: SearchLangRow(
                            isEnglish: isEnglish,
                            changeLang: _changeLanguage,
                            onSelectNew: widget.onSelectNew,
                          ),
                        ),
                      ),
                      if (continueCard != null)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 18, 14, 0),
                            child: continueCard,
                          ),
                        ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 18, 14, 0),
                          child: DiscoverBanner(
                            onSurprise: () {
                              _onSurpriseMe(seriesList);
                            },
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 28, 14, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Divider(height: 1, thickness: 1, color: divider),
                              const SizedBox(height: 16),
                              Text(
                                AppTexts.popularNow,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.8,
                                  height: 1.1,
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.92)
                                      : const Color(0xFF1A1A1A),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                width: 48,
                                height: 3,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (seriesList.isEmpty &&
                          state.popularRequestState != RequestState.loading)
                        _buildEmptyState(isDark, divider)
                      else
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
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
                                  mediaUrl: (series.episodes.isNotEmpty)
                                      ? series.episodes.first.mediaUrl
                                      : "",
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
                                  onSelected: (selectedEpisode, queue) =>
                                      _onPodcastSelected(
                                        selectedEpisode,
                                        queue,
                                      ),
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
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 20,
                              horizontal: 24,
                            ),
                            child: Center(
                              child: SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppColors.primary2,
                                ),
                              ),
                            ),
                          ),
                        ),

                      if (state.popularRequestState == RequestState.error &&
                          seriesList.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 24,
                              horizontal: 20,
                            ),
                            child: Center(
                              child: Column(
                                children: [
                                  Text(
                                    AppTexts.failedLoadMorePodcasts,
                                    textAlign: TextAlign.center,
                                    style: AppTextStyles.font14Black.copyWith(
                                      color: isDark
                                          ? Colors.white70
                                          : Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        _loadMore(state.currentPage),
                                    icon: const Icon(Icons.refresh, size: 18),
                                    label: Text(AppTexts.tryAgain),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.primary2,
                                      side: BorderSide(color: divider),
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
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(bool isDark, Color divider) {
    final fg = isDark
        ? Colors.white.withValues(alpha: 0.9)
        : const Color(0xFF1A1A1A);

    return SliverToBoxAdapter(
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 32),
          padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.large,
            vertical: AppPadding.xlarge,
          ),
          constraints: const BoxConstraints(maxWidth: 400),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF141414) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: divider, width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.podcasts_outlined,
                size: 40,
                color: isDark ? Colors.white38 : Colors.black38,
              ),
              const SizedBox(height: 20),
              Text(
                AppTexts.noPodcastsFound,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                  color: fg,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: CustomElevatedButton(
                  text: AppTexts.reload,
                  onPressed: () => _loadSelectedLang(),
                  backgroundColor: AppColors.primary2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
