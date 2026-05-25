import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/discover_banner.dart';
import 'package:liste/screens/listener_flow/widgets/listener_joy_banner.dart';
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

  static const double _scrollCacheExtent = 320;

  static const Color _kCanvas = Color(0xFFF6F9FC);
  static const Color _kSurface = Colors.white;
  static const Color _kInkPrimary = Color(0xFF0F1419);
  static const Color _kHairline = Color(0xFFE2E8F0);
  static const List<BoxShadow> _kCardShadow = [
    BoxShadow(color: Color(0x12000000), blurRadius: 20, offset: Offset(0, 6)),
  ];
  static const List<BoxShadow> _kHeroShadow = [
    BoxShadow(color: Color(0x282172B3), blurRadius: 28, offset: Offset(0, 10)),
  ];

  ThemeData _homeLightTheme(BuildContext context) {
    final base = Theme.of(context);
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    );
    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: _kCanvas,
      canvasColor: _kCanvas,
      cardColor: _kCanvas,
      colorScheme: scheme,
      dividerColor: _kHairline,
    );
  }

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

  void _fetchPodcasts({
    int page = 1,
    bool isRefresh = false,

    /// After a failed load-more / offline, normal throttles must not block retry.
    bool bypassFetchGuards = false,
  }) {
    if (_isCurrentlyFetching && !isRefresh && !bypassFetchGuards) return;

    final now = DateTime.now();
    if (page > 1 &&
        now.difference(_lastRequestTime) < const Duration(seconds: 2) &&
        !isRefresh &&
        !bypassFetchGuards) {
      return;
    }

    if (page <= _lastRequestedPage &&
        !isRefresh &&
        !bypassFetchGuards &&
        page != 1) {
      return;
    }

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

  /// Retries the next page after [RequestState.error] (e.g. network came back).
  void _retryPopularLoadMore(HomeState state) {
    setState(() => _isLoadingMore = false);
    _fetchPodcasts(page: state.currentPage + 1, bypassFetchGuards: true);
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

  String _timeBasedGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return AppTexts.homeGreetingMorning;
    if (hour < 17) return AppTexts.homeGreetingAfternoon;
    return AppTexts.homeGreetingEvening;
  }

  Widget _buildGreetingHeader({
    required int seriesCount,
    required int savedCount,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _timeBasedGreeting(),
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            height: 1.1,
            color: _kInkPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 22,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.primary, AppColors.primary2],
            ),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            height: 1.2,
            color: _kInkPrimary,
          ),
        ),
      ],
    );
  }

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

  PodcastSeriesModel? _dailySpotlightSeries(List<PodcastSeriesModel> list) {
    final playable = list
        .where((s) => s.episodes.any((e) => e.hasPlayableMedia))
        .toList();
    if (playable.isEmpty) return null;
    final d = DateTime.now();
    final seed = d.year * 10000 + d.month * 100 + d.day;
    final rnd = Random(seed);
    return playable[rnd.nextInt(playable.length)];
  }

  Widget _spotlightCover(String imageUrl) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (imageUrl.isEmpty) {
          return const ColoredBox(
            color: Color(0xFF1A2B3D),
            child: Center(
              child: Icon(
                Icons.podcasts_rounded,
                color: Colors.white54,
                size: 48,
              ),
            ),
          );
        }
        return CompactCachedImage(
          imageUrl: imageUrl,
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          preset: NetworkImagePreset.thumb,
          fit: BoxFit.cover,
          errorWidget: (_) => const ColoredBox(
            color: Color(0xFF1A2B3D),
            child: Icon(
              Icons.podcasts_rounded,
              color: Colors.white54,
              size: 48,
            ),
          ),
        );
      },
    );
  }

  Widget _todaysPickSpotlight({required PodcastSeriesModel series}) {
    final firstPlayable = series.episodes.firstWhere((e) => e.hasPlayableMedia);
    final raw = series.imageUrl.trim();
    final sub = _plainEpisodeTitle(series.description);
    final desc = sub.length > 100 ? '${sub.substring(0, 97)}…' : sub;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () {
          HapticFeedback.mediumImpact();
          _onPodcastSelected(firstPlayable, series.episodes);
        },
        child: Ink(
          height: 196,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: _kHeroShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _spotlightCover(raw),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.08),
                        Colors.black.withValues(alpha: 0.55),
                        Colors.black.withValues(alpha: 0.82),
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          AppTexts.homeTodaysPick.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        series.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                          letterSpacing: -0.3,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        desc.isNotEmpty ? desc : AppTexts.homeTodaysPickHint,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.play_arrow_rounded,
                                color: AppColors.primary2,
                                size: 22,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                AppTexts.homePlayNow,
                                style: const TextStyle(
                                  color: AppColors.primary2,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget? _continueListeningCard(HomeState homeState) {
    final last = homeState.lastListenEntity;
    if (homeState.lastListenState != RequestState.loaded ||
        last == null ||
        !last.episodeModel.hasPlayableMedia) {
      return null;
    }

    final ep = last.episodeModel;
    final title = _plainEpisodeTitle(ep.title);

    return Material(
      color: Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _onContinueListeningResume(last),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.28),
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: ep.imageUrl.isNotEmpty
                      ? CompactCachedImage(
                          imageUrl: ep.imageUrl,
                          width: 64,
                          height: 64,
                          preset: NetworkImagePreset.mini,
                          errorWidget: (_) => const ColoredBox(
                            color: Color(0xFFE8EEF5),
                            child: Icon(
                              Icons.headphones_rounded,
                              color: AppColors.primary2,
                            ),
                          ),
                        )
                      : const ColoredBox(
                          color: Color(0xFFE8EEF5),
                          child: Icon(
                            Icons.headphones_rounded,
                            color: AppColors.primary2,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 14,
                          color: AppColors.primary2.withValues(alpha: 0.9),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          AppTexts.continueListening,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                            color: AppColors.primary2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title.isEmpty ? ep.title : title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: _kInkPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primary2],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary2.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 28,
                ),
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
          previous.lastListenState != current.lastListenState ||
          previous.error != current.error,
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
          previous.lastListenState != current.lastListenState ||
          previous.error != current.error,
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
                return Theme(
                  data: _homeLightTheme(context),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(color: Colors.white),
                    child: SafeArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const ListenerJoyBanner(
                            padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
                          ),
                          const Expanded(
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: GridShimmer(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              final continueCard = _continueListeningCard(state);
              final spotlight = _dailySpotlightSeries(seriesList);
              final savedCount = favState.favListUUIDS.length;

              return Theme(
                data: _homeLightTheme(context),
                child: DecoratedBox(
                  decoration: const BoxDecoration(color: Colors.white),
                  child: SafeArea(
                    child: CustomScrollView(
                      controller: _scrollController,
                      cacheExtent: _scrollCacheExtent,
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                            child: _buildGreetingHeader(
                              seriesCount: seriesList.length,
                              savedCount: savedCount,
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                            child: SearchLangRow(
                              isEnglish: isEnglish,
                              changeLang: _changeLanguage,
                              onSelectNew: widget.onSelectNew,
                            ),
                          ),
                        ),
                        const ListenerJoyBannerSliver(
                          padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
                        ),
                        if (continueCard != null)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                              child: continueCard,
                            ),
                          ),
                        if (spotlight != null)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                              child: _todaysPickSpotlight(series: spotlight),
                            ),
                          ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                            child: DiscoverBanner(
                              onSurprise: () {
                                _onSurpriseMe(seriesList);
                              },
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                            child: _buildSectionHeader(AppTexts.popularNow),
                          ),
                        ),
                        if (seriesList.isEmpty &&
                            state.popularRequestState != RequestState.loading)
                          state.popularRequestState == RequestState.error
                              ? _buildPopularLoadErrorState(state)
                              : _buildEmptyState()
                        else
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverGrid(
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    childAspectRatio: 0.68,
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
                                      _messageForPopularPaginationFailure(
                                        state,
                                      ),
                                      textAlign: TextAlign.center,
                                      style: AppTextStyles.font14Black.copyWith(
                                        color: _kInkPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          _retryPopularLoadMore(state),
                                      icon: const Icon(Icons.refresh, size: 18),
                                      label: Text(AppTexts.tryAgain),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.primary2,
                                        side: const BorderSide(
                                          color: _kHairline,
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
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  bool _looksLikeNetworkIssue(String? message) {
    if (message == null || message.trim().isEmpty) return true;
    final m = message.toLowerCase();
    return m.contains('internet') ||
        m.contains('network') ||
        m.contains('timeout') ||
        m.contains('connection') ||
        m.contains('socket') ||
        m.contains('host lookup') ||
        m.contains('failed host') ||
        m.contains('timed out');
  }

  String _messageForPopularFirstLoadFailure(HomeState state) {
    if (_looksLikeNetworkIssue(state.error)) return AppTexts.noInternet;
    return state.error?.trim().isNotEmpty == true
        ? state.error!.trim()
        : AppTexts.problemLoadingPodcast;
  }

  String _messageForPopularPaginationFailure(HomeState state) {
    if (_looksLikeNetworkIssue(state.error)) return AppTexts.noInternet;
    return AppTexts.failedLoadMorePodcasts;
  }

  Widget _buildPopularLoadErrorState(HomeState state) {
    final msg = _messageForPopularFirstLoadFailure(state);
    return SliverToBoxAdapter(
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.large,
            vertical: AppPadding.xlarge,
          ),
          constraints: const BoxConstraints(maxWidth: 400),
          decoration: BoxDecoration(
            color: _kSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _kHairline),
            boxShadow: _kCardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: 44,
                color: Colors.grey.shade600,
              ),
              const SizedBox(height: 20),
              Text(
                msg,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                  color: _kInkPrimary,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: CustomElevatedButton(
                  text: AppTexts.tryAgain,
                  onPressed: () => _fetchPodcasts(page: 1, isRefresh: true),
                  backgroundColor: AppColors.primary2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SliverToBoxAdapter(
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.large,
            vertical: AppPadding.xlarge,
          ),
          constraints: const BoxConstraints(maxWidth: 400),
          decoration: BoxDecoration(
            color: _kSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _kHairline),
            boxShadow: _kCardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.podcasts_outlined,
                size: 40,
                color: Colors.grey.shade500,
              ),
              const SizedBox(height: 20),
              Text(
                AppTexts.noPodcastsFound,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                  color: _kInkPrimary,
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
