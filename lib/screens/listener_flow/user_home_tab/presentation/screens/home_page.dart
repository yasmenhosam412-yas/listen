import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/widgets/coach_companion_card.dart';
import 'package:liste/core/coach/widgets/coach_reflection_sheet.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/nav_shape.dart';
import 'package:liste/core/widgets/scroll_to_top_button.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episodes_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_category_sections.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_egyptian_section.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_continue_strip.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_greeting_header.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_pinned_toolbar.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_recommended_sections.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_remindery_ad.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_popular_states.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_talkers_section.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_following_section.dart';
import 'package:liste/screens/listener_flow/smart_mix/smart_mix.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/featured_creators_strip.dart';
import 'package:liste/screens/listener_flow/following/following_screen.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/pages/channel_details_screen.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/talker_episodes_sheet.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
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

  bool _switchingLang = false;
  int _categoryReloadToken = 0;

  int _lastRequestedPage = 0;
  bool _isCurrentlyFetching = false;
  bool _isLoadingMore = false;
  Timer? _scrollLoadDebounce;

  DateTime _lastRequestTime = DateTime.now().subtract(
    const Duration(seconds: 10),
  );

  bool _playTransitionInFlight = false;
  int _playRequestId = 0;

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

  List<Genre> _activeGenres() => selectedGenresFromFavorites(widget.favedCats);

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

  Future<void> _changeLanguage() async {
    setState(() {
      isEnglish = !isEnglish;
      _lastRequestedPage = 0;
      _switchingLang = true;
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
    _playTransitionInFlight = true;
    final requestId = ++_playRequestId;

    try {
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

        final result = await sl<GetPodcastEpisodesUseCase>().call(seriesUuid);
        if (!mounted || requestId != _playRequestId) return;

        final fetched = result.fold((_) => <EpisodeModel>[], (eps) => eps);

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

      if (!mounted || requestId != _playRequestId) return;

      final queue = orderedPlayableQueue(resolved, queueSource);
      if (queue.isEmpty) {
        Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
        return;
      }

      if (VideoOverlay.opensFor(resolved)) {
        HapticFeedback.lightImpact();
        VideoOverlay.show(
          context,
          resolved,
          useTelevisionChrome: VideoOverlay.useTelevisionChromeFor(resolved),
        );
        return;
      }

      _startPlayback(resolved, Duration.zero, queue, holdInFlight: true);
    } finally {
      if (mounted && requestId == _playRequestId) {
        Future<void>.delayed(const Duration(milliseconds: 700), () {
          if (mounted && requestId == _playRequestId) {
            _playTransitionInFlight = false;
          }
        });
      } else if (mounted) {
        // A newer request owns the flag.
      } else {
        _playTransitionInFlight = false;
      }
    }
  }

  void _playTalkerSeries(PodcastSeriesModel series) {
    final episodes = [
      for (final episode in series.episodes)
        if (episode.isListableEpisode) episode,
    ];
    EpisodeModel? first;
    for (final episode in episodes) {
      if (episode.hasPlayableMedia) {
        first = episode;
        break;
      }
    }
    first ??= episodes.isNotEmpty ? episodes.first : null;
    if (first == null) {
      _openTalkerSeries(series);
      return;
    }
    _onTalkerEpisodeSelected(first, episodes);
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
    _playTransitionInFlight = true;
    final requestId = ++_playRequestId;

    try {
      final episode = last.episodeModel;
      if (!episode.hasPlayableMedia) {
        Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
        return;
      }

      // YouTube / TV continue items open in the overlay — never the mini player.
      if (VideoOverlay.opensFor(episode)) {
        HapticFeedback.lightImpact();
        if (!mounted || requestId != _playRequestId) return;
        VideoOverlay.show(
          context,
          episode,
          useTelevisionChrome: VideoOverlay.useTelevisionChromeFor(episode),
        );
        return;
      }

      final local = await PodcastProgressStore().getProgress(episode.uuid);
      final remote = last.position;
      final seconds = (local != null && local.inSeconds > remote.inSeconds)
          ? local.inSeconds
          : remote.inSeconds;

      if (!mounted || requestId != _playRequestId) return;

      final resolved = resolvePlayableEpisode(episode, [episode]);
      if (resolved == null) {
        Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
        return;
      }

      if (VideoOverlay.opensFor(resolved)) {
        HapticFeedback.lightImpact();
        VideoOverlay.show(
          context,
          resolved,
          useTelevisionChrome: VideoOverlay.useTelevisionChromeFor(resolved),
        );
        return;
      }

      final queue = orderedPlayableQueue(resolved, [episode]);
      if (queue.isEmpty) {
        Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
        return;
      }

      _startPlayback(
        resolved,
        Duration(seconds: seconds),
        queue,
        holdInFlight: true,
      );
    } finally {
      if (mounted && requestId == _playRequestId) {
        Future<void>.delayed(const Duration(milliseconds: 700), () {
          if (mounted && requestId == _playRequestId) {
            _playTransitionInFlight = false;
          }
        });
      } else if (!mounted) {
        _playTransitionInFlight = false;
      }
    }
  }

  void _onRemoveContinueItem(LastListenEntity item) {
    final uid = item.uid.isNotEmpty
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
    List<EpisodeModel> queue, {
    bool holdInFlight = false,
  }) {
    if (VideoOverlay.opensFor(episode)) {
      if (!holdInFlight) {
        _playTransitionInFlight = true;
      }
      HapticFeedback.lightImpact();
      VideoOverlay.show(
        context,
        episode,
        useTelevisionChrome: VideoOverlay.useTelevisionChromeFor(episode),
      );
      if (!holdInFlight) {
        final requestId = _playRequestId;
        Future<void>.delayed(const Duration(milliseconds: 400), () {
          if (mounted && requestId == _playRequestId) {
            _playTransitionInFlight = false;
          }
        });
      }
      return;
    }

    if (!holdInFlight) {
      _playTransitionInFlight = true;
    }
    HapticFeedback.lightImpact();
    widget.onSelectNew(episode, position, queue);
    if (!holdInFlight) {
      final requestId = _playRequestId;
      Future<void>.delayed(const Duration(milliseconds: 700), () {
        if (mounted && requestId == _playRequestId) {
          _playTransitionInFlight = false;
        }
      });
    }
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
          if (_switchingLang) {
            setState(() => _switchingLang = false);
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
        final seriesList = _switchingLang
            ? <PodcastSeriesModel>[]
            : (state.popularContentModel?.podcastSeries ?? []);
        final continueItems = _continueListeningItems(state);
        final showInitialLoading =
            _switchingLang ||
            (state.popularRequestState == RequestState.loading &&
                seriesList.isEmpty);

        return RefreshIndicator(
          color: AppColors.primary2,
          onRefresh: () async {
            setState(() => _categoryReloadToken++);
            _fetchPodcasts(page: 1, isRefresh: true);
          },
          child: Theme(
            data: HomePageTheme.pageTheme(context),
            child: ColoredBox(
              color: HomePageTheme.canvas,
              child: Column(
                children: [
                  Expanded(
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
                            scrollCacheExtent: ScrollCacheExtent.pixels(HomePageTheme.scrollCacheExtent),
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
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    12,
                                    16,
                                    4,
                                  ),
                                  child: HomeGreetingHeader(
                                    key: ValueKey(
                                      'greeting_${context.locale.languageCode}',
                                    ),
                                  ),
                                ),
                              ),
                              const SliverToBoxAdapter(
                                child: HomePlayoAd(),
                              ),
                              SliverToBoxAdapter(
                                child: CoachCompanionCard(
                                  userInterests: favedCats,
                                  seriesList: seriesList.isNotEmpty
                                      ? seriesList
                                      : (state
                                                .popularContentModel
                                                ?.podcastSeries ??
                                            const []),
                                  publishedSeries: context
                                      .watch<PublishBloc>()
                                      .state
                                      .publishedPodcasts,
                                  lang: _getLangCode(),
                                  onPlay: _onPodcastSelected,
                                  onWriteReflection: () {
                                    if (continueItems.isNotEmpty) {
                                      final ep =
                                          continueItems.first.episodeModel;
                                      CoachReflectionSheet.open(
                                        context,
                                        episode: ep,
                                        episodeTitle: ep.title,
                                        sourceName: ep.source ?? '',
                                      );
                                      return;
                                    }
                                    Toasts.displayToast(
                                      AppTexts.coachReflectionNeedEpisode,
                                    );
                                  },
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
                                child: SmartMixButton(
                                  onPlay: widget.onSelectNew,
                                ),
                              ),
                              SliverToBoxAdapter(
                                child: FeaturedCreatorsStrip(
                                  onOpen: (uid) {
                                    final published = context
                                        .read<PublishBloc>()
                                        .state
                                        .publishedPodcasts;
                                    for (final series in published) {
                                      if (series.userId == uid ||
                                          series.uuid == uid) {
                                        _openTalkerSeries(series);
                                        return;
                                      }
                                    }
                                  },
                                ),
                              ),
                              SliverToBoxAdapter(
                                child: HomeFollowingSection(
                                  reloadToken: _categoryReloadToken,
                                  onPlay: (episode, queue) {
                                    widget.onSelectNew(
                                      episode,
                                      Duration.zero,
                                      queue,
                                    );
                                  },
                                  onOpenFollowing: () {
                                    openFollowingListScreen(
                                      context,
                                      onPlay: widget.onSelectNew,
                                    );
                                  },
                                ),
                              ),
                              SliverToBoxAdapter(
                                child: HomeTalkersSection(
                                  onPlaySeries: _playTalkerSeries,
                                  onOpenEpisodes: _openTalkerSeries,
                                ),
                              ),
                              const SliverToBoxAdapter(
                                child: HomeSisterAppsAd(),
                              ),
                              SliverToBoxAdapter(
                                child: HomeRecommendedSections(
                                  reloadToken: _categoryReloadToken,
                                  onSelected: _onPodcastSelected,
                                ),
                              ),
                              SliverToBoxAdapter(
                                child: HomeEgyptianSection(
                                  lang: _getLangCode(),
                                  reloadToken: _categoryReloadToken,
                                  onSelected: _onPodcastSelected,
                                ),
                              ),
                              HomeCategorySections(
                                lang: _getLangCode(),
                                favedCats: favedCats,
                                reloadToken: _categoryReloadToken,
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
                              const SliverToBoxAdapter(
                                child: SizedBox(height: 16),
                              ),
                            ],
                          ),
                        ),
                        ScrollToTopButton(
                          visible: _showScrollToTop,
                          onPressed: scrollToTop,
                          bottom: 12,
                        ),
                      ],
                    ),
                  ),
                  // Ads paused while the app is fully free.
                  // const BannerAdWidget(),
                  SizedBox(
                    height: ListenerBottomNavBar.clearance(
                      MediaQuery.paddingOf(context).bottom,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
