import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/listening_minutes_store.dart';
import 'package:liste/core/global/listening_streak_store.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/core/widgets/nav_shape.dart';
import 'package:liste/screens/listener_flow/audio_books/quran_playback.dart';
import 'package:liste/screens/listener_flow/continue_tab/continue_listening_studio.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/channel_episode_hydrator.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/pages/channel_details_screen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episode_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episodes_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_store.dart';

class ContinueListeningTab extends StatefulWidget {
  const ContinueListeningTab({super.key, required this.onSelectNew});

  final void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  )
  onSelectNew;

  @override
  State<ContinueListeningTab> createState() => ContinueListeningTabState();
}

class ContinueListeningTabState extends State<ContinueListeningTab> {
  final ScrollController _scrollController = ScrollController();
  final ListeningStreakStore _streakStore = ListeningStreakStore();
  ListeningStreakInfo _streak = ListeningStreakInfo.empty;
  ListeningSnapshot _listening = ListeningSnapshot.empty;
  final Map<String, EpisodeModel> _firstByShow = {};
  final Map<String, List<EpisodeModel>> _episodesByShow = {};
  final Set<String> _pendingFirst = {};
  final Set<String> _resolvedFirst = {};
  String? _openingId;
  bool _pickingRandom = false;
  bool _buildingPlusQueue = false;

  @override
  void initState() {
    super.initState();
    ShowWishlistStore.instance.ensureLoaded();
    ListeningMinutesStore.instance.revision.addListener(_onMinutesChanged);
    final progress = context.read<ProfileBloc>().state;
    if (progress.progressState != RequestState.loaded ||
        progress.userProgressModel == null) {
      context.read<ProfileBloc>().add(const GetUserProgressEvent());
    }
    if (progress.completedState != RequestState.loaded ||
        progress.userCompltedModel == null) {
      context.read<ProfileBloc>().add(const GetUserCompletedEvent());
    }
    _loadStats();
  }

  @override
  void dispose() {
    ListeningMinutesStore.instance.revision.removeListener(_onMinutesChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _onMinutesChanged() {
    _loadStats();
  }

  void scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _loadStats() async {
    final streak = await _streakStore.getInfo();
    final listening = await ListeningMinutesStore.instance.snapshot();
    if (!mounted) return;
    setState(() {
      _streak = streak;
      _listening = listening;
    });
  }

  Future<void> _refresh() async {
    context.read<ProfileBloc>().add(const GetUserProgressEvent());
    context.read<ProfileBloc>().add(const GetUserCompletedEvent());
    await ShowWishlistStore.instance.ensureLoaded();
    await _loadStats();
  }

  Future<void> _pickGoal() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _GoalPicker(current: _listening.dailyGoalMinutes);
      },
    );
    if (picked == null) return;
    await ListeningMinutesStore.instance.setDailyGoal(picked);
  }

  void _scheduleFirstEpisodes(List<ShowWishlistItem> items) {
    for (final item in items) {
      if (item.id.isEmpty ||
          _resolvedFirst.contains(item.id) ||
          _pendingFirst.contains(item.id)) {
        continue;
      }
      _pendingFirst.add(item.id);
      _loadFirstEpisode(item);
    }
  }

  Future<void> _loadFirstEpisode(ShowWishlistItem item) async {
    try {
      final resolved = await _resolveShow(item);
      if (!mounted) return;
      setState(() {
        _resolvedFirst.add(item.id);
        if (resolved.episodes.isNotEmpty) {
          _episodesByShow[item.id] = resolved.episodes;
          _firstByShow[item.id] = resolved.episodes.first;
        }
      });
    } finally {
      _pendingFirst.remove(item.id);
    }
  }

  Future<_ResolvedShow> _resolveShow(ShowWishlistItem item) async {
    final published = await ChannelEpisodeHydrator().fetchPublishedEpisodes(
      publisherId: item.publisherId,
    );
    final publishedEpisodes = _oldestListable([
      if (published != null) ...published,
    ]);
    if (publishedEpisodes.isNotEmpty) {
      return _ResolvedShow(episodes: publishedEpisodes, published: true);
    }

    var best = _oldestListable(item.toSeries().episodes);
    var seriesId = item.uuid.isNotEmpty ? item.uuid : item.id;
    var userId = item.userId.isNotEmpty ? item.userId : item.publisherId;
    final catalogIds = <String>{
      if (item.uuid.trim().isNotEmpty) item.uuid.trim(),
      if (item.userId.trim().isNotEmpty) item.userId.trim(),
      if (item.id.trim().isNotEmpty) item.id.trim(),
    };
    for (final id in catalogIds) {
      final result = await sl<GetPodcastEpisodesUseCase>().call(id);
      final fetched = result.fold((_) => <EpisodeModel>[], (eps) => eps);
      final listable = _oldestListable(fetched);
      if (listable.length > best.length) {
        best = listable;
        seriesId = item.uuid.isNotEmpty ? item.uuid : id;
        userId = item.userId.isNotEmpty ? item.userId : id;
      }
      if (best.length > 1) break;
    }
    return _ResolvedShow(
      episodes: best,
      published: false,
      seriesId: seriesId,
      userId: userId,
    );
  }

  Future<void> _openSaved(ShowWishlistItem item) async {
    if (_openingId != null) return;
    setState(() => _openingId = item.id);
    try {
      final resolved = await _resolveShow(item);
      if (!mounted) return;
      HapticFeedback.lightImpact();
      if (resolved.episodes.isNotEmpty) {
        setState(() {
          _episodesByShow[item.id] = resolved.episodes;
          _firstByShow[item.id] = resolved.episodes.first;
        });
      }
      var series = item.toSeries();
      if (resolved.published) {
        series = series.copyWith(
          episodes: resolved.episodes,
          userId: item.publisherId,
        );
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ChannelDetailsScreen(
              series: series,
              onSelectNew: widget.onSelectNew,
              userId: item.publisherId,
            ),
          ),
        );
        return;
      }

      series = series.copyWith(
        uuid: resolved.seriesId,
        episodes: resolved.episodes,
        userId: resolved.userId,
      );
      await PodcastEpisodesSheet.show(
        context,
        seriesUuid: series.uuid.isNotEmpty ? series.uuid : item.id,
        initialEpisodes: resolved.episodes,
        seriesCoverUrl: series.imageUrl,
        series: series,
        onSelected: (episode, queue) {
          widget.onSelectNew(episode, Duration.zero, queue);
        },
      );
    } finally {
      if (mounted) setState(() => _openingId = null);
    }
  }

  Future<void> _playResume(UserProgressModel item) async {
    final current = _episodeFromProgress(item);
    final queue = await _queueFrom(current);
    if (!mounted || queue.isEmpty) return;
    HapticFeedback.lightImpact();
    widget.onSelectNew(queue.first, Duration(seconds: item.progress), queue);
  }

  /// Episodes from [current] through the end of its show, oldest first.
  Future<List<EpisodeModel>> _queueFrom(EpisodeModel current) async {
    final series = await _seriesOf(current);
    final index = series.indexWhere((episode) => episode.uuid == current.uuid);
    if (index <= 0) return series;
    return series.sublist(index);
  }

  Future<List<EpisodeModel>> _seriesOf(EpisodeModel current) async {
    var seriesId = (current.userId ?? '').trim();
    if (seriesId.isEmpty) {
      final result = await sl<GetPodcastEpisodeUseCase>().call(current.uuid);
      final detailed = result.fold<EpisodeModel?>(
        (_) => null,
        (episode) => episode,
      );
      seriesId = (detailed?.userId ?? '').trim();
    }
    var series = <EpisodeModel>[];
    if (seriesId.isNotEmpty) {
      final catalog = await sl<GetPodcastEpisodesUseCase>().call(seriesId);
      series = catalog.fold((_) => <EpisodeModel>[], _oldestListable);
      if (series.isEmpty) {
        final published = await ChannelEpisodeHydrator().fetchPublishedEpisodes(
          publisherId: seriesId,
        );
        series = _oldestListable([
          if (published != null) ...published,
        ]);
      }
    }
    if (!series.any((episode) => episode.uuid == current.uuid)) {
      return [current];
    }
    return series;
  }

  Future<void> _playRandom() async {
    if (_pickingRandom) return;
    final home = context.read<HomeBloc>().state;
    final seed = home.lastListenEntity?.isPlayable == true
        ? home.lastListenEntity!.episodeModel
        : home.lastListens
              .where((item) => item.isPlayable)
              .map((item) => item.episodeModel)
              .firstOrNull;
    if (seed == null) {
      Toasts.displayToast(AppTexts.continueRandomEmpty);
      return;
    }
    setState(() => _pickingRandom = true);
    try {
      final series = await _seriesOf(seed);
      if (!mounted || series.isEmpty) return;
      final start = Random().nextInt(series.length);
      final queue = series.sublist(start);
      HapticFeedback.lightImpact();
      widget.onSelectNew(queue.first, Duration.zero, queue);
    } finally {
      if (mounted) setState(() => _pickingRandom = false);
    }
  }

  /// Assumes ~30 min episodes when duration is unknown.
  static int _estimatedRemainingMinutes(UserProgressModel item) {
    final heard = item.progress ~/ 60;
    return (30 - heard).clamp(5, 30);
  }

  List<UserProgressModel> _catchUpSorted(List<UserProgressModel> items) {
    final sorted = List<UserProgressModel>.from(items);
    sorted.sort((a, b) {
      final byLeft = _estimatedRemainingMinutes(a)
          .compareTo(_estimatedRemainingMinutes(b));
      if (byLeft != 0) return byLeft;
      final aTime = a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return aTime.compareTo(bTime);
    });
    return sorted;
  }

  Future<void> _playCatchUpAll() async {
    if (_buildingPlusQueue) return;
    if (!PremiumAccess.guardListenerCore(context)) return;
    final items = _resumable(context.read<ProfileBloc>().state.userProgressModel);
    if (items.isEmpty) {
      Toasts.displayToast(AppTexts.continuePlusEmptyQueue);
      return;
    }
    setState(() => _buildingPlusQueue = true);
    try {
      final ordered = _catchUpSorted(items);
      final queue = [
        for (final item in ordered) _episodeFromProgress(item),
      ];
      if (queue.isEmpty) return;
      HapticFeedback.lightImpact();
      widget.onSelectNew(
        queue.first,
        Duration(seconds: ordered.first.progress),
        queue,
      );
    } finally {
      if (mounted) setState(() => _buildingPlusQueue = false);
    }
  }

  Future<void> _playFinishToday() async {
    if (_buildingPlusQueue) return;
    if (!PremiumAccess.guardListenerCore(context)) return;

    final remaining = _listening.remainingGoalMinutes;
    if (remaining <= 0) {
      Toasts.displayToast(AppTexts.continuePlusGoalDone);
      return;
    }

    final items = _resumable(context.read<ProfileBloc>().state.userProgressModel);
    if (items.isEmpty) {
      Toasts.displayToast(AppTexts.continuePlusEmptyQueue);
      return;
    }

    setState(() => _buildingPlusQueue = true);
    try {
      final ordered = _catchUpSorted(items);
      final picked = <UserProgressModel>[];
      var filled = 0;
      for (final item in ordered) {
        if (filled >= remaining) break;
        picked.add(item);
        filled += _estimatedRemainingMinutes(item);
      }
      if (picked.isEmpty) {
        Toasts.displayToast(AppTexts.continuePlusEmptyQueue);
        return;
      }
      final queue = [
        for (final item in picked) _episodeFromProgress(item),
      ];
      HapticFeedback.lightImpact();
      widget.onSelectNew(
        queue.first,
        Duration(seconds: picked.first.progress),
        queue,
      );
    } finally {
      if (mounted) setState(() => _buildingPlusQueue = false);
    }
  }

  Future<void> _playFirst(ShowWishlistItem item) async {
    var episodes = _episodesByShow[item.id];
    if (episodes == null || episodes.isEmpty) {
      final resolved = await _resolveShow(item);
      if (!mounted) return;
      episodes = resolved.episodes;
      if (episodes.isNotEmpty) {
        setState(() {
          _resolvedFirst.add(item.id);
          _episodesByShow[item.id] = episodes!;
          _firstByShow[item.id] = episodes.first;
        });
      }
    }
    if (episodes.isEmpty) return;
    HapticFeedback.lightImpact();
    widget.onSelectNew(episodes.first, Duration.zero, episodes);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: AppColors.primary2,
            backgroundColor: HomePageTheme.surface,
            onRefresh: _refresh,
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppTexts.navContinue,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              color: HomePageTheme.inkPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: HomePageTheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            onTap: _buildingPlusQueue ? null : _playCatchUpAll,
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: _buildingPlusQueue
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: HomePageTheme.inkMuted,
                                      ),
                                    )
                                  : Icon(
                                      PremiumAccess.isPremium(context)
                                          ? Icons.playlist_play_rounded
                                          : Icons.lock_rounded,
                                      size: 20,
                                      color: HomePageTheme.inkPrimary,
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        FilledButton.icon(
                          onPressed: _pickingRandom ? null : _playRandom,
                          style: FilledButton.styleFrom(
                            backgroundColor: HomePageTheme.inkPrimary,
                            foregroundColor: HomePageTheme.canvas,
                            disabledBackgroundColor: HomePageTheme.surfaceMuted,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: _pickingRandom
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: HomePageTheme.inkMuted,
                                  ),
                                )
                              : const Icon(Icons.shuffle_rounded, size: 18),
                          label: Text(
                            AppTexts.continueRandom,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: BlocBuilder<ProfileBloc, ProfileState>(
                    buildWhen: (prev, curr) =>
                        prev.userCompltedModel != curr.userCompltedModel,
                    builder: (context, state) {
                      final now = DateTime.now();
                      final today = DateTime(now.year, now.month, now.day);
                      final weekStart = now.subtract(
                        Duration(days: now.weekday - 1),
                      );
                      final week = DateTime(
                        weekStart.year,
                        weekStart.month,
                        weekStart.day,
                      );
                      final premium = context.watch<PremiumCubit>().state.isPremium;
                      return ContinueListeningStudio(
                        streak: _streak,
                        listening: _listening,
                        completedToday: _completedSince(
                          state.userCompltedModel,
                          today,
                        ),
                        completedWeek: _completedSince(
                          state.userCompltedModel,
                          week,
                        ),
                        onSetGoal: _pickGoal,
                        onFinishToday: _playFinishToday,
                        isPremium: premium,
                      );
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: _SectionTitle(
                  titleKey: _Section.continueListening,
                )),
                BlocBuilder<ProfileBloc, ProfileState>(
                  buildWhen: (prev, curr) =>
                      prev.userProgressModel != curr.userProgressModel ||
                      prev.progressState != curr.progressState,
                  builder: (context, state) {
                    final loading =
                        state.progressState == RequestState.loading &&
                        (state.userProgressModel == null ||
                            state.userProgressModel!.isEmpty);
                    if (loading) {
                      return const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      );
                    }
                    final items = _resumable(state.userProgressModel);
                    if (items.isEmpty) {
                      return SliverToBoxAdapter(
                        child: _EmptyLine(text: AppTexts.continueTabEmpty),
                      );
                    }
                    return SliverToBoxAdapter(
                      child: SizedBox(
                        height: _railHeight,
                        child: ListView.separated(
                          key: const PageStorageKey<String>(
                            'continue_resume_rail',
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: items.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return SizedBox(
                              width: _railCardWidth,
                              child: _ResumeCard(
                                item: item,
                                onTap: () => _playResume(item),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
                const SliverToBoxAdapter(
                  child: _SectionTitle(titleKey: _Section.listenLater),
                ),
                ValueListenableBuilder<List<ShowWishlistItem>>(
                  valueListenable: ShowWishlistStore.instance.items,
                  builder: (context, items, _) {
                    if (items.isEmpty) {
                      return SliverToBoxAdapter(
                        child: _EmptyLine(text: AppTexts.wishlistEmpty),
                      );
                    }
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      _scheduleFirstEpisodes(items);
                    });
                    return SliverToBoxAdapter(
                      child: SizedBox(
                        height: _railHeight,
                        child: ListView.separated(
                          key: const PageStorageKey<String>(
                            'continue_listen_later_rail',
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: items.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return SizedBox(
                              width: _railCardWidth,
                              child: _SavedShowTile(
                                item: item,
                                firstEpisode: _firstByShow[item.id],
                                opening: _openingId == item.id,
                                onTap: () => _playFirst(item),
                                onOpen: () => _openSaved(item),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: ListenerBottomNavBar.clearance(bottom) + 120,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

int _completedSince(List<UserProgressModel>? items, DateTime start) {
  if (items == null || items.isEmpty) return 0;
  return items.where((item) {
    final at = item.updatedAt;
    return at != null && !at.isBefore(start);
  }).length;
}

List<UserProgressModel> _resumable(List<UserProgressModel>? items) {
  final list = [
    for (final item in items ?? const <UserProgressModel>[])
      if (item.uuid.trim().isNotEmpty &&
          item.audioUrl.trim().isNotEmpty &&
          item.progress > 2)
        item,
  ];
  list.sort((a, b) {
    final aTime = a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final bTime = b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return bTime.compareTo(aTime);
  });
  return list;
}

EpisodeModel _episodeFromProgress(UserProgressModel item) {
  return EpisodeModel(
    uuid: item.uuid,
    title: plainEpisodeTitle(item.title),
    description: '',
    mediaUrl: item.audioUrl,
    imageUrl: item.imageUrl,
    contentType: ContentType.podcast,
  );
}

const double _railCardWidth = 148;
const double _railCoverSize = 124;
const double _railHeight = 220;

enum _Section { continueListening, listenLater }

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.titleKey});

  final _Section titleKey;

  @override
  Widget build(BuildContext context) {
    final title = titleKey == _Section.continueListening
        ? AppTexts.continueListening
        : AppTexts.wishlistTitle;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: HomePageTheme.inkPrimary,
        ),
      ),
    );
  }
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          height: 1.4,
          fontWeight: FontWeight.w600,
          color: HomePageTheme.inkMuted,
        ),
      ),
    );
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.item, required this.onTap});

  final UserProgressModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = plainEpisodeTitle(item.title);
    final position = _clock(Duration(seconds: item.progress));
    return _CardShell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _Cover(url: item.imageUrl, size: _railCoverSize),
          const SizedBox(height: 8),
          Text(
            title.isEmpty ? item.title : title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            position,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primary2,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalPicker extends StatelessWidget {
  const _GoalPicker({required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Material(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppTexts.continueSetGoal,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final minutes in ListeningMinutesStore.goalChoices)
                    ChoiceChip(
                      label: Text(AppTexts.continueMinutesShort(minutes)),
                      selected: minutes == current,
                      selectedColor: AppColors.primary2,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: minutes == current
                            ? Colors.white
                            : HomePageTheme.inkPrimary,
                      ),
                      onSelected: (_) => Navigator.of(context).pop(minutes),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResolvedShow {
  const _ResolvedShow({
    required this.episodes,
    required this.published,
    this.seriesId = '',
    this.userId = '',
  });

  final List<EpisodeModel> episodes;
  final bool published;
  final String seriesId;
  final String userId;
}

List<EpisodeModel> _oldestListable(List<EpisodeModel> episodes) {
  final listable = [
    for (final episode in episodes)
      if (episode.isListableEpisode) episode,
  ];
  if (listable.any(isQuranEpisode)) {
    final sorted = List<EpisodeModel>.from(listable)
      ..sort((a, b) {
        final left = quranSurahNumber(a) ?? 0;
        final right = quranSurahNumber(b) ?? 0;
        return left.compareTo(right);
      });
    return sorted;
  }
  return EpisodeModel.oldestFirst(listable);
}

class _SavedShowTile extends StatelessWidget {
  const _SavedShowTile({
    required this.item,
    required this.firstEpisode,
    required this.opening,
    required this.onTap,
    required this.onOpen,
  });

  final ShowWishlistItem item;
  final EpisodeModel? firstEpisode;
  final bool opening;
  final VoidCallback onTap;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final episodeTitle = firstEpisode == null
        ? ''
        : plainEpisodeTitle(firstEpisode!.title);
    return _CardShell(
      onTap: opening ? null : onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: _railCoverSize,
            width: _railCoverSize,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _Cover(url: item.imageUrl, size: _railCoverSize),
                Positioned(
                  top: 6,
                  right: 6,
                  child: Material(
                    color: HomePageTheme.surface.withValues(alpha: 0.92),
                    shape: const CircleBorder(),
                    child: opening
                        ? const Padding(
                            padding: EdgeInsets.all(8),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: onOpen,
                            icon: Icon(
                              Icons.queue_music_rounded,
                              size: 18,
                              color: HomePageTheme.inkPrimary,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              height: 1.2,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            episodeTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: episodeTitle.isEmpty
                  ? Colors.transparent
                  : HomePageTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: HomePageTheme.hairline),
          ),
          child: Padding(padding: const EdgeInsets.all(10), child: child),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.url, this.size = _railCoverSize});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final image = url.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: size,
        height: size,
        child: image.isEmpty
            ? ColoredBox(
                color: HomePageTheme.surfaceMuted,
                child: Icon(
                  Icons.podcasts_rounded,
                  color: HomePageTheme.inkMuted,
                ),
              )
            : CompactCachedImage(
                imageUrl: image,
                width: size,
                height: size,
                preset: NetworkImagePreset.thumb,
              ),
      ),
    );
  }
}

String _clock(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (hours > 0) return '$hours:$minutes:$seconds';
  return '$minutes:$seconds';
}
