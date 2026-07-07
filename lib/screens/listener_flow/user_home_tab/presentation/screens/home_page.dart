import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/widgets/listener_joy_banner.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_category_keywords.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_compact_toolbar.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_continue_strip.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_pinned_toolbar.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_popular_grid.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_popular_states.dart';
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
    NotificationService.syncUnreadCountFromStorage();
    _loadSelectedLang();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollLoadDebounce?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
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
    if (!mounted) return;
    setState(() => isEnglish = prefs.getBool('isEnglish') ?? false);
    _fetchPodcasts(page: 1, isRefresh: true);
  }

  void _fetchPodcasts({
    int page = 1,
    bool isRefresh = false,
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
        category: selectedGenresFromFavorites(widget.favedCats),
        lang: _getLangCode(),
        page: page,
        limit: homePopularPageSize,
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
      if ((state.popularContentModel?.podcastSeries.length ?? 0) == 0) return;
      if (!_scrollController.hasClients) return;
      if (_scrollController.position.maxScrollExtent > 80) return;

      _loadMore(state.currentPage);
    });
  }

  String _getLangCode() => isEnglish ? 'ENGLISH' : 'ARABIC';

  void _openSearchForCategory(ListeningCategory category) {
    context.pushNamed(
      Routes.search,
      extra: {
        'new': widget.onSelectNew,
        'lang': 'ARABIC',
        'initialQuery': category.arabicName,
      },
    );
  }

  Future<void> _changeLanguage() async {
    setState(() {
      isEnglish = !isEnglish;
      _lastRequestedPage = 0;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isEnglish', isEnglish);
    _fetchPodcasts(page: 1, isRefresh: true);
  }

  void _onPodcastSelected(EpisodeModel episode, List<EpisodeModel> episodes) {
    if (_playTransitionInFlight) return;

    final queueSource = episodes.any((e) => e.uuid == episode.uuid)
        ? episodes
        : <EpisodeModel>[episode, ...episodes];

    final resolved = resolvePlayableEpisode(episode, queueSource);
    if (resolved == null) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }

    final queue = orderedPlayableQueue(resolved, queueSource);
    if (queue.isEmpty) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }

    _startPlayback(resolved, Duration.zero, queue);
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

    final resolved = resolvePlayableEpisode(episode, [episode]);
    if (resolved == null) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }

    final queue = orderedPlayableQueue(resolved, [episode]);
    if (queue.isEmpty) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }

    _startPlayback(resolved, Duration(seconds: seconds), queue);
  }

  void _startPlayback(
    EpisodeModel episode,
    Duration position,
    List<EpisodeModel> queue,
  ) {
    _playTransitionInFlight = true;
    HapticFeedback.lightImpact();
    widget.onSelectNew(episode, position, queue);
    Future<void>.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _playTransitionInFlight = false;
    });
  }

  LastListenEntity? _continueListeningTarget(HomeState homeState) {
    final last = homeState.lastListenEntity;
    if (homeState.lastListenState != RequestState.loaded ||
        last == null ||
        !last.episodeModel.hasPlayableMedia) {
      return null;
    }
    return last;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    context.locale;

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
        final continueTarget = _continueListeningTarget(state);

        return RefreshIndicator(
          color: AppColors.primary2,
          onRefresh: () async => _fetchPodcasts(page: 1, isRefresh: true),
          child: BlocBuilder<FavBloc, FavState>(
            buildWhen: (previous, current) =>
                previous.favListUUIDS != current.favListUUIDS,
            builder: (context, favState) {
              if (state.popularRequestState == RequestState.loading &&
                  seriesList.isEmpty) {
                return _HomeLoadingShell(
                  isEnglish: isEnglish,
                  onToggleLanguage: _changeLanguage,
                  onSelectNew: widget.onSelectNew,
                );
              }

              return Theme(
                data: HomePageTheme.pageTheme(context),
                child: ColoredBox(
                  color: HomePageTheme.surface,
                  child: SafeArea(
                    bottom: false,
                    child: CustomScrollView(
                      controller: _scrollController,
                      cacheExtent: HomePageTheme.scrollCacheExtent,
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      slivers: [
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: HomePinnedToolbarDelegate(
                            isEnglish: isEnglish,
                            isDark:
                                Theme.of(context).brightness == Brightness.dark,
                            onToggleLanguage: _changeLanguage,
                            onSelectNew: widget.onSelectNew,
                          ),
                        ),
                        if (continueTarget != null)
                          SliverToBoxAdapter(
                            child: HomeContinueStrip(
                              lastListen: continueTarget,
                              onResume: () =>
                                  _onContinueListeningResume(continueTarget),
                            ),
                          ),
                        SliverToBoxAdapter(
                          child: HomeCategoryKeywords(
                            onKeywordTap: _openSearchForCategory,
                          ),
                        ),
                        const ListenerJoyBannerSliver(),
                        if (seriesList.isEmpty &&
                            state.popularRequestState != RequestState.loading)
                          state.popularRequestState == RequestState.error
                              ? HomePopularLoadErrorSliver(
                                  state: state,
                                  onRetry: () =>
                                      _fetchPodcasts(page: 1, isRefresh: true),
                                )
                              : HomePopularEmptySliver(
                                  onReload: _loadSelectedLang,
                                )
                        else
                          HomePopularGridSliver(
                            seriesList: seriesList,
                            favUuids: favState.favListUUIDS,
                            onSelected: _onPodcastSelected,
                          ),
                        if (state.popularRequestState == RequestState.loading &&
                            seriesList.isNotEmpty)
                          const HomePopularLoadingMoreSliver(),
                        if (state.popularRequestState == RequestState.error &&
                            seriesList.isNotEmpty)
                          HomePopularPaginationErrorSliver(
                            state: state,
                            onRetry: () => _retryPopularLoadMore(state),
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
}

class _HomeLoadingShell extends StatelessWidget {
  const _HomeLoadingShell({
    required this.isEnglish,
    required this.onToggleLanguage,
    required this.onSelectNew,
  });

  final bool isEnglish;
  final VoidCallback onToggleLanguage;
  final void Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: ColoredBox(
        color: HomePageTheme.surface,
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HomeCompactToolbar(
                isEnglish: isEnglish,
                onToggleLanguage: onToggleLanguage,
                onSelectNew: onSelectNew,
              ),
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: GridShimmer(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
