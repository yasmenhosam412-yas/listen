import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/nav_shape.dart';
import 'package:liste/core/widgets/scroll_to_top_button.dart';
import 'package:liste/core/monetization/banner_ad_widget.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episodes_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_continue_strip.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_genre_filters.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_greeting_header.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_mood_mix.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_top_listeners.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_pinned_toolbar.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_popular_grid.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_remindery_ad.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_popular_states.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_talkers_section.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/pages/channel_details_screen.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/talker_episodes_sheet.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/become_talker_banner.dart';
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
      PodcastHomePageAllCategoriesState();
}

class PodcastHomePageAllCategoriesState
    extends State<PodcastHomePageAllCategories>
    with AutomaticKeepAliveClientMixin {
  bool isEnglish = false;
  final ScrollController _scrollController = ScrollController();
  bool _showScrollToTop = false;

  ListeningCategory? _selectedCategory;
  bool _switchingGenre = false;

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
    _loadSelectedContentLang();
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
    final shouldShow = position.pixels > 420;
    if (shouldShow != _showScrollToTop && mounted) {
      setState(() => _showScrollToTop = shouldShow);
    }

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

  void scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  List<String> _resolvedFavedCats(HomeState state) {
    if (state.favedCategories.isNotEmpty) return state.favedCategories;
    return widget.favedCats;
  }

  Future<void> _loadSelectedContentLang() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => isEnglish = prefs.getBool('isEnglish') ?? false);
    _fetchPodcasts(page: 1, isRefresh: true);
  }

  List<Genre> _activeGenres() => homeFeedGenres(
    selectedCategory: _selectedCategory,
    favedCats: widget.favedCats,
  );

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
        category: _activeGenres(),
        lang: _getLangCode(),
        page: page,
        limit: homePopularPageSize,
      ),
    );
  }

  void _onGenreSelected(ListeningCategory? category) {
    if (_selectedCategory == category) return;
    setState(() {
      _selectedCategory = category;
      _switchingGenre = true;
      _lastRequestedPage = 0;
      _isLoadingMore = false;
      _isCurrentlyFetching = false;
    });
    _fetchPodcasts(page: 1, isRefresh: true, bypassFetchGuards: true);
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

  String get _feedSectionTitle {
    final cat = _selectedCategory;
    if (cat == null) return AppTexts.popularNow;
    return cat.displayName;
  }

  Future<void> _changeLanguage() async {
    setState(() {
      isEnglish = !isEnglish;
      _lastRequestedPage = 0;
      _switchingGenre = true;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isEnglish', isEnglish);
    _fetchPodcasts(page: 1, isRefresh: true);
  }

  Future<void> _onPodcastSelected(
    EpisodeModel episode,
    List<EpisodeModel> episodes,
  ) async {
    if (_playTransitionInFlight) return;

    var queueSource = episodes.any((e) => e.uuid == episode.uuid)
        ? List<EpisodeModel>.from(episodes)
        : <EpisodeModel>[episode, ...episodes];

    var resolved = resolvePlayableEpisode(episode, queueSource);

    if (resolved == null) {
      final seriesUuid = (episode.userId ?? '').trim().isNotEmpty
          ? episode.userId!.trim()
          : episode.uuid.trim();
      if (seriesUuid.isEmpty) {
        Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
        return;
      }

      _playTransitionInFlight = true;
      final result = await sl<GetPodcastEpisodesUseCase>().call(
        seriesUuid,
        forceRefresh: true,
      );
      if (!mounted) {
        _playTransitionInFlight = false;
        return;
      }

      final fetched = result.fold((_) => <EpisodeModel>[], (eps) => eps);
      _playTransitionInFlight = false;

      if (fetched.isEmpty) {
        Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
        return;
      }

      queueSource = fetched;
      final preferred = fetched.any((e) => e.uuid == episode.uuid)
          ? episode
          : fetched.first;
      resolved = resolvePlayableEpisode(preferred, fetched);
      if (resolved == null) {
        Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
        return;
      }
    }

    final queue = orderedPlayableQueue(resolved, queueSource);
    if (queue.isEmpty) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }

    _startPlayback(resolved, Duration.zero, queue);
  }

  void _openTalkerSeries(PodcastSeriesModel series) {
    TalkerEpisodesSheet.show(
      context,
      series: series,
      episodes: series.episodes,
      onSelected: _onTalkerEpisodeSelected,
      onOpenChannel: () => _pushTalkerChannel(series),
    );
  }

  void _pushTalkerChannel(PodcastSeriesModel series) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChannelDetailsScreen(
          series: series,
          onSelectNew: widget.onSelectNew,
          userId: (series.userId?.isNotEmpty == true)
              ? series.userId!
              : series.uuid,
        ),
      ),
    );
  }

  void _onTalkerEpisodeSelected(
    EpisodeModel episode,
    List<EpisodeModel> queue,
  ) {
    final sourced = [
      for (final item in queue)
        item.copyWith(
          source: item.contentType == ContentType.rss ? 'RSS' : 'Published',
        ),
    ];
    final latest = sourced.firstWhere(
      (item) => item.uuid == episode.uuid,
      orElse: () => episode.copyWith(
        source: episode.contentType == ContentType.rss ? 'RSS' : 'Published',
      ),
    );
    if (VideoOverlay.opensFor(latest)) {
      VideoOverlay.show(
        context,
        latest,
        useTelevisionChrome: VideoOverlay.useTelevisionChromeFor(latest),
      );
      return;
    }
    _onPodcastSelected(latest, sourced);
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

  void _onRemoveContinueItem(LastListenEntity item) {
    final uid =
        item.uid.isNotEmpty
            ? item.uid
            : FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    context.read<HomeBloc>().add(
      RemoveLastListenEvent(uid: uid, episodeUuid: item.episodeModel.uuid),
    );
  }

  void _onClearContinueListening() {
    final uid =
        context.read<HomeBloc>().state.lastListenEntity?.uid ??
        (context.read<HomeBloc>().state.lastListens.isNotEmpty
            ? context.read<HomeBloc>().state.lastListens.first.uid
            : FirebaseAuth.instance.currentUser?.uid);
    if (uid == null || uid.isEmpty) return;
    context.read<HomeBloc>().add(ClearLastListenEvent(uid: uid));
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

  List<LastListenEntity> _continueListeningItems(HomeState homeState) {
    final seen = <String>{};
    final items = <LastListenEntity>[];

    void addItem(LastListenEntity? item) {
      if (item == null || !item.isPlayable) return;
      if (!seen.add(item.episodeModel.uuid)) return;
      items.add(item);
    }

    addItem(homeState.lastListenEntity);
    for (final item in homeState.lastListens) {
      addItem(item);
    }
    return items;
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
          if (_switchingGenre) {
            setState(() => _switchingGenre = false);
          }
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
          previous.lastListens != current.lastListens ||
          previous.lastListenState != current.lastListenState ||
          previous.error != current.error ||
          previous.favedCategories != current.favedCategories,
      builder: (context, state) {
        final favedCats = _resolvedFavedCats(state);
        final seriesList = _switchingGenre
            ? <PodcastSeriesModel>[]
            : (state.popularContentModel?.podcastSeries ?? []);
        final continueItems = _continueListeningItems(state);
        final showInitialLoading =
            _switchingGenre ||
            (state.popularRequestState == RequestState.loading &&
                seriesList.isEmpty);

        return RefreshIndicator(
          color: AppColors.primary2,
          onRefresh: () async => _fetchPodcasts(page: 1, isRefresh: true),
          child: BlocBuilder<FavBloc, FavState>(
            buildWhen: (previous, current) =>
                previous.favListUUIDS != current.favListUUIDS,
            builder: (context, favState) {
              return Theme(
                data: HomePageTheme.pageTheme(context),
                child: ColoredBox(
                  color: HomePageTheme.canvas,
                  child: Stack(
                    children: [
                      Positioned(
                        top: -80,
                        right: -60,
                        child: IgnorePointer(
                          child: Container(
                            width: 220,
                            height: 220,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  AppColors.amber.withValues(
                                    alpha: HomePageTheme.isDark ? 0.16 : 0.18,
                                  ),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      SafeArea(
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
                                    Theme.of(context).brightness ==
                                    Brightness.dark,
                                onToggleLanguage: _changeLanguage,
                                onSelectNew: widget.onSelectNew,
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                                child: HomeGreetingHeader(
                                  key: ValueKey(
                                    'greeting_${context.locale.languageCode}',
                                  ),
                                ),
                              ),
                            ),
                            if (continueItems.isNotEmpty)
                              SliverToBoxAdapter(
                                child: HomeContinueStrip(
                                  items: continueItems,
                                  onResume: _onContinueListeningResume,
                                  onRemove: _onRemoveContinueItem,
                                  onClearAll: _onClearContinueListening,
                                ),
                              ),
                            SliverToBoxAdapter(
                              child: HomeMoodMix(
                                key: ValueKey(
                                  'mood_mix_${favedCats.join('|')}',
                                ),
                                favedCats: favedCats,
                                seriesList: seriesList.isNotEmpty
                                    ? seriesList
                                    : (state
                                              .popularContentModel
                                              ?.podcastSeries ??
                                          const []),
                                lang: _getLangCode(),
                                onPlay: _onPodcastSelected,
                              ),
                            ),
                            const SliverToBoxAdapter(child: HomeTopListeners()),
                            SliverToBoxAdapter(
                              child: HomeGenreFilters(
                                selected: _selectedCategory,
                                onSelected: _onGenreSelected,
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: HomeTalkersSection(
                                selectedCategory: _selectedCategory,
                                onOpenSeries: _openTalkerSeries,
                              ),
                            ),
                            const SliverToBoxAdapter(child: HomeReminderyAd()),
                            const SliverToBoxAdapter(child: HomeBannerAd()),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  4,
                                ),
                                child: BecomeTalkerBanner(
                                  categories: favedCats,
                                ),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  8,
                                ),
                                child: HomeSectionHeader(
                                  title: _feedSectionTitle,
                                ),
                              ),
                            ),
                            if (showInitialLoading)
                              const SliverToBoxAdapter(
                                child: SizedBox(
                                  height: 420,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: GridShimmer(),
                                  ),
                                ),
                              )
                            else if (seriesList.isEmpty &&
                                state.popularRequestState !=
                                    RequestState.loading)
                              state.popularRequestState == RequestState.error
                                  ? HomePopularLoadErrorSliver(
                                      state: state,
                                      onRetry: () => _fetchPodcasts(
                                        page: 1,
                                        isRefresh: true,
                                      ),
                                    )
                                  : HomePopularEmptySliver(
                                      onReload: _loadSelectedContentLang,
                                    )
                            else
                              HomePopularGridSliver(
                                seriesList: seriesList,
                                favUuids: favState.favListUUIDS,
                                onSelected: _onPodcastSelected,
                              ),
                            if (!showInitialLoading &&
                                state.popularRequestState ==
                                    RequestState.loading &&
                                seriesList.isNotEmpty)
                              const HomePopularLoadingMoreSliver(),
                            if (!showInitialLoading &&
                                state.popularRequestState ==
                                    RequestState.error &&
                                seriesList.isNotEmpty)
                              HomePopularPaginationErrorSliver(
                                state: state,
                                onRetry: () => _retryPopularLoadMore(state),
                              ),
                            SliverToBoxAdapter(
                              child: SizedBox(
                                height:
                                    100 + MediaQuery.paddingOf(context).bottom,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ScrollToTopButton(
                        visible: _showScrollToTop,
                        onPressed: scrollToTop,
                        bottom: ListenerBottomNavBar.clearance(
                          MediaQuery.paddingOf(context).bottom,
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
}
