import 'dart:async';
import 'dart:math' as math;
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/coach/coach_milestone_rewards.dart';
import 'package:liste/core/coach/coach_points_store.dart';
import 'package:liste/core/coach/coach_welcome_back_store.dart';
import 'package:liste/core/coach/widgets/coach_points_burst.dart';
import 'package:liste/core/coach/widgets/coach_reflection_sheet.dart';
import 'package:liste/core/coach/widgets/coach_welcome_back_sheet.dart';
import 'package:liste/core/global/listening_minutes_store.dart';
import 'package:liste/core/global/listening_streak_store.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/system_volume.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/continue_tab/continue_listening_tab.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/pages/audio_books_tab.dart';
import 'package:liste/screens/listener_flow/audio_books/quran_playback.dart';
import 'package:liste/screens/listener_flow/offline_library/offline_playback.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_cubit.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/utils/published_listen_statics.dart';
import 'package:liste/screens/listener_flow/challenges/data/challenges_store.dart';
import 'package:liste/screens/listener_flow/challenges/presentation/challenges_page.dart';
import 'package:liste/screens/listener_flow/clubs/club_activity.dart';
import 'package:liste/screens/listener_flow/clubs/club_discussion_sheet.dart';
import 'package:liste/screens/listener_flow/clubs/listening_clubs.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/screens/fav_screen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/save_lastlisten_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/save_progress_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/profile_page.dart';
import '../../core/widgets/confetti_celebration.dart';
import '../../core/widgets/mini_player.dart';
import '../../core/widgets/nav_shape.dart';
import '../../main.dart';

class MainScreenListener extends StatefulWidget {
  final List<String> categories;
  final String? episodeId;
  final String? type;
  final String? channelId;
  final String? open;
  final String? clubId;

  const MainScreenListener({
    super.key,
    required this.categories,
    this.episodeId,
    this.type,
    this.channelId,
    this.open,
    this.clubId,
  });

  @override
  State<MainScreenListener> createState() => _MainScreenListenerState();
}

class _MainScreenListenerState extends State<MainScreenListener>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final List<bool> _tabEverOpened = [true, false, false, false, false];
  final List<Widget?> _tabPageCache = List<Widget?>.filled(5, null);
  final GlobalKey<PodcastHomePageAllCategoriesState> _homeTabKey =
      GlobalKey<PodcastHomePageAllCategoriesState>();
  final GlobalKey<ContinueListeningTabState> _continueTabKey =
      GlobalKey<ContinueListeningTabState>();
  final GlobalKey<QuranTabState> _quranTabKey = GlobalKey<QuranTabState>();

  int currentIndex = 0;

  bool showMiniPlayer = false;
  EpisodeModel? currentPodcast;
  List<EpisodeModel> currentPodcastEpisodes = [];
  Timer? _progressSaveTimer;
  Timer? _progressKickoffTimer;
  StreamSubscription<PlaybackState>? _playbackStateSub;
  StreamSubscription<MediaItem?>? _mediaItemSub;
  HomeBloc? _homeBloc;
  ProfileBloc? _profileBloc;
  PublishBloc? _publishBloc;
  PremiumCubit? _premiumCubit;
  OfflineLibraryCubit? _offlineLibrary;
  String? _lastHandledEpisodeId;
  String? _lastUnavailableToastId;
  String? _lastCompletedEpisodeUuid;
  String? _lastPublishedViewUuid;
  final Set<String> _coachPromptedEpisodes = {};

  int _lastSavedSeconds = -1;
  bool _streakRecordedThisSession = false;
  bool _disposing = false;
  Duration? _trackedDuration;
  int _audioLoadGen = 0;
  /// Episode the UI selected; blocks stale mediaItem sync until audio catches up.
  String? _desiredPodcastUuid;

  Offset? _fabOffset;
  Offset? _fabPointerStart;
  Offset? _fabOffsetAtPointerDown;
  bool _fabDidDrag = false;

  final PodcastProgressStore _progressStore = PodcastProgressStore();
  final ListeningStreakStore _streakStore = ListeningStreakStore();

  static const double _fabSize = 64;
  static const double _fabEdge = 16;
  static const double _fabDragSlop = 8;

  String? get _deeplinkEpisodeId {
    final id = widget.episodeId?.trim();
    if (id == null || id.isEmpty) return null;
    return id;
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
    _listenToAudioHandler();
    _listenToActiveEpisodeChanges();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_canUseContext) return;

      // Restore episode state if audio is already active (e.g. after rebuild).
      // Only auto-reveal the mini player when something is actually playing.
      _syncFromAudioHandler(
        revealMiniPlayer: audioHandler.playbackState.value.playing,
      );

      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        _homeBloc?.add(GetLastListenEvent(uid: uid));
        _homeBloc?.add(
          GetProfileCategoriesEvent(uid: uid, seed: widget.categories),
        );
        unawaited(ChallengesStore().ensureDailyHeadToHead());
      }

      final deepId = _deeplinkEpisodeId;
      if (deepId != null) {
        _homeBloc?.add(
          GetPodcastDeepEvent(
            uuid: deepId,
            type: widget.type ?? "",
            channelId: widget.channelId ?? "",
          ),
        );
      }

      if (widget.open == 'challenges') {
        openChallengesPage(context);
      }
      if (widget.open == 'clubs') {
        openListeningClubs(
          context,
          onPlay: _onSelectNewPodcast,
          initialClubId: widget.clubId,
        );
      }
      _scheduleCoachWelcomeBack();
    });
  }

  @override
  void didUpdateWidget(covariant MainScreenListener oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(widget.categories, oldWidget.categories)) {
      _tabPageCache[0] = null;
    }
    final newId = _deeplinkEpisodeId;
    final prev = oldWidget.episodeId?.trim();
    final prevDeep = (prev == null || prev.isEmpty) ? null : prev;
    if (newId != null && newId != prevDeep) {
      _lastUnavailableToastId = null;
      _homeBloc?.add(
        GetPodcastDeepEvent(
          uuid: newId,
          type: widget.type ?? "",
          channelId: widget.channelId ?? "",
        ),
      );
    }
    if (widget.open == 'challenges' && oldWidget.open != 'challenges') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_canUseContext) return;
        openChallengesPage(context);
      });
    }
    if (widget.open == 'clubs' &&
        (oldWidget.open != 'clubs' || oldWidget.clubId != widget.clubId)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_canUseContext) return;
        openListeningClubs(
          context,
          onPlay: _onSelectNewPodcast,
          initialClubId: widget.clubId,
        );
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _homeBloc = context.read<HomeBloc>();
    _profileBloc = context.read<ProfileBloc>();
    _publishBloc = context.read<PublishBloc>();
    _premiumCubit = context.read<PremiumCubit>();
    _offlineLibrary = context.read<OfflineLibraryCubit>();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposing) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _flushListenProgress();
      unawaited(CoachWelcomeBackStore().markOpen());
    } else if (state == AppLifecycleState.resumed) {
      _scheduleCoachWelcomeBack();
    }
  }

  void _scheduleCoachWelcomeBack() {
    if (_disposing || !_canUseContext) return;
    unawaited(maybeShowCoachWelcomeBack(context));
  }

  @override
  void dispose() {
    _disposing = true;
    WidgetsBinding.instance.removeObserver(this);
    _progressSaveTimer?.cancel();
    _progressKickoffTimer?.cancel();
    _playbackStateSub?.cancel();
    _mediaItemSub?.cancel();
    _flushListenProgress();
    super.dispose();
  }

  void _flushListenProgress() {
    final episode = currentPodcast ?? _activeHandlerEpisode();
    if (episode == null || episode.uuid.isEmpty) return;
    final playerPos = audioHandler.player.position;
    final statePos = audioHandler.playbackState.value.position;
    final position =
        playerPos.inMilliseconds >= statePos.inMilliseconds ? playerPos : statePos;
    if (position.inSeconds <= 0) return;
    _saveProgress(episode, position);
  }

  void changeTap(int index) {
    if (index == currentIndex) {
      _scrollActiveTabToTop(index);
      return;
    }
    setState(() {
      currentIndex = index;
      _tabEverOpened[index] = true;
    });
  }

  void _scrollActiveTabToTop(int index) {
    if (index == 0) {
      _homeTabKey.currentState?.scrollToTop();
      return;
    }
    if (index == 1) {
      _continueTabKey.currentState?.scrollToTop();
      return;
    }
    if (index == 2) {
      _quranTabKey.currentState?.scrollToTop();
    }
  }

  Widget _tabSlot(int index) {
    if (!_tabEverOpened[index]) return const SizedBox.shrink();
    return _tabPageCache[index] ??= _buildPage(index);
  }

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return PodcastHomePageAllCategories(
          key: _homeTabKey,
          onSelectNew: _onSelectNewPodcast,
          favedCats: widget.categories,
        );
      case 1:
        return ContinueListeningTab(
          key: _continueTabKey,
          onSelectNew: _onSelectNewPodcast,
        );
      case 2:
        return QuranTab(
          key: _quranTabKey,
          onSelectNew: _onSelectNewPodcast,
          playingQuranSurah: () {
            final current = currentPodcast;
            if (current == null || !isQuranEpisode(current)) return null;
            return quranSurahNumber(current);
          },
        );
      case 3:
        return FavScreen(onSelectNew: _onSelectNewPodcast);
      case 4:
        return ListenerProfilePage(
          onSelectNew: _onSelectNewPodcast,
          onOpenFavourites: () => changeTap(3),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  void _listenToAudioHandler() {
    _playbackStateSub = audioHandler.playbackState.listen((state) async {
      if (_disposing) return;
      if (state.processingState == AudioProcessingState.completed) {
        final episode = _resolveFinishedEpisode(state);
        if (episode != null) {
          await _onEpisodeFinished(episode, state);
        }
        return;
      }
      if (!state.playing) return;
      final episode = currentPodcast ?? _resolveFinishedEpisode(state);
      if (episode == null) return;
      _maybeFinishFromPosition(episode, state.position);
    });
  }

  void _listenToActiveEpisodeChanges() {
    _mediaItemSub = audioHandler.mediaItem.listen((item) {
      if (_disposing || item == null) return;
      final newUuid = (item.extras?['uuid'] as String?)?.trim() ?? '';
      final previous = currentPodcast;
      if (previous != null &&
          previous.uuid.isNotEmpty &&
          newUuid.isNotEmpty &&
          previous.uuid != newUuid) {
        _maybeFinishFromPosition(
          previous,
          Duration(seconds: _lastSavedSeconds.clamp(0, 1 << 30)),
          duration: _trackedDuration,
        );
      }
      _syncFromAudioHandler(item: item);
    });
  }

  void _syncFromAudioHandler({MediaItem? item, bool revealMiniPlayer = false}) {
    if (!_canUseContext) return;
    final active = item ?? audioHandler.mediaItem.value;
    if (active == null) return;

    final mediaUrl = active.id.trim();
    if (mediaUrl.isEmpty) return;

    final uuid = (active.extras?['uuid'] as String?)?.trim() ?? '';
    final resolved =
        (uuid.isNotEmpty ? _findEpisodeByUuid(uuid) : null) ??
        _episodeFromMediaItem(active);

    if (!resolved.hasPlayableMedia && mediaUrl.isEmpty) return;

    final episode = resolved.hasPlayableMedia
        ? resolved
        : resolved.copyWith(mediaUrl: mediaUrl);

    final desired = (_desiredPodcastUuid ?? '').trim();
    if (desired.isNotEmpty && episode.uuid.trim() != desired) {
      // Still loading the user's pick — don't snap UI back to the previous track.
      return;
    }
    if (desired.isNotEmpty && episode.uuid.trim() == desired) {
      _desiredPodcastUuid = null;
    }

    final playing = audioHandler.playbackState.value.playing;
    final shouldReveal = revealMiniPlayer || playing;
    final unchanged =
        currentPodcast?.uuid == episode.uuid &&
        currentPodcast?.mediaUrl == episode.mediaUrl &&
        (!shouldReveal || showMiniPlayer);

    if (unchanged) {
      if (playing && episode.uuid.isNotEmpty) {
        _startProgressSaving(episode.uuid);
      }
      return;
    }

    if (!_canUseContext) return;
    setState(() {
      currentPodcast = episode;
      if (shouldReveal) showMiniPlayer = true;
    });

    _recordPublishedViewIfNeeded(episode);

    if (playing && episode.uuid.isNotEmpty) {
      _startProgressSaving(episode.uuid);
    }
  }

  EpisodeModel? _activeHandlerEpisode() {
    final item = audioHandler.mediaItem.value;
    if (item == null || item.id.trim().isEmpty) return null;
    final uuid = (item.extras?['uuid'] as String?)?.trim() ?? '';
    final resolved =
        (uuid.isNotEmpty ? _findEpisodeByUuid(uuid) : null) ??
        _episodeFromMediaItem(item);
    if (resolved.hasPlayableMedia) return resolved;
    if (item.id.trim().isEmpty) return null;
    return resolved.copyWith(mediaUrl: item.id);
  }

  EpisodeModel? _findEpisodeByUuid(String uuid) {
    if (uuid.isEmpty) return null;
    if (currentPodcast?.uuid == uuid) return currentPodcast;
    for (final ep in currentPodcastEpisodes) {
      if (ep.uuid == uuid) return ep;
    }
    final item = audioHandler.mediaItem.value;
    if (item != null && item.extras?['uuid'] == uuid) {
      return _episodeFromMediaItem(item);
    }
    return null;
  }

  EpisodeModel? _resolveFinishedEpisode(PlaybackState state) {
    final item = audioHandler.mediaItem.value;
    if (item != null) {
      final uuid = item.extras?['uuid'] as String?;
      if (uuid != null && uuid.isNotEmpty) {
        return _findEpisodeByUuid(uuid);
      }
    }
    return currentPodcast;
  }

  EpisodeModel _episodeFromMediaItem(MediaItem item) {
    final contentTypeName = item.extras?['contentType'] as String?;
    var contentType = ContentType.podcast;
    if (contentTypeName != null) {
      for (final t in ContentType.values) {
        if (t.name == contentTypeName) {
          contentType = t;
          break;
        }
      }
    }
    return EpisodeModel(
      uuid: item.extras?['uuid'] as String? ?? '',
      title: item.title,
      description: item.displayDescription ?? '',
      mediaUrl: OfflinePlayback.remoteUrlOf(item),
      imageUrl: item.artUri?.toString() ?? '',
      source: item.extras?['source'] as String?,
      userId: item.extras?['userId'] as String?,
      contentType: contentType,
      podcastName: () {
        final extra = (item.extras?['podcastName'] as String? ?? '').trim();
        if (extra.isNotEmpty) return extra;
        final album = (item.album ?? '').trim();
        if (album.isNotEmpty && album.toLowerCase() != 'listen') return album;
        return '';
      }(),
    );
  }

  bool _hasNextEpisodeInQueue(PlaybackState state) {
    final queue = audioHandler.queue.value;
    if (queue.length <= 1) return false;
    final index = state.queueIndex ?? audioHandler.player.currentIndex;
    if (index == null) return false;
    return index < queue.length - 1;
  }

  bool _isEffectivelyFinished(Duration position, Duration? duration) {
    if (duration == null || duration.inSeconds < 10) return false;
    if (position.inSeconds <= 0) return false;
    if (position >= duration) return true;
    final remaining = duration - position;
    if (remaining.inSeconds <= 12) return true;
    return position.inMilliseconds / duration.inMilliseconds >= 0.9;
  }

  void _maybeFinishFromPosition(
    EpisodeModel episode,
    Duration position, {
    Duration? duration,
  }) {
    if (_lastCompletedEpisodeUuid == episode.uuid) return;
    if (!_isEffectivelyFinished(
      position,
      duration ?? _currentAudioDuration(),
    )) {
      return;
    }
    unawaited(_onEpisodeFinished(episode, audioHandler.playbackState.value));
  }

  /// Called when a single episode ends — not when an entire series/queue is done.
  Future<void> _onEpisodeFinished(
    EpisodeModel episode,
    PlaybackState state, {
    bool stopPlayback = false,
  }) async {
    if (episode.uuid.isEmpty) return;
    if (_lastCompletedEpisodeUuid == episode.uuid) return;
    _lastCompletedEpisodeUuid = episode.uuid;

    final duration = audioHandler.mediaItem.value?.duration;
    final totalSeconds = duration?.inSeconds ?? 0;
    final playingUuid =
        (audioHandler.mediaItem.value?.extras?['uuid'] as String?)?.trim() ??
        '';
    final alreadyOnNext =
        playingUuid.isNotEmpty && playingUuid != episode.uuid;
    final isLastInQueue =
        !alreadyOnNext && (stopPlayback || !_hasNextEpisodeInQueue(state));

    await _progressStore.saveProgress(
      episode.uuid,
      Duration.zero,
      isCompleted: true,
    );
    await _streakStore.recordListening();
    _streakRecordedThisSession = true;

    if (_disposing) return;

    CoachPointsAward? listenAward;
    CoachPointsAward? playlistAward;
    final challengeAwards = <({CoachPointsAward award, String subtitle})>[];
    try {
      if (mounted) {
        final coachCubit = context.read<CoachCubit>();
        listenAward = await coachCubit.awardListenPoints(episode.uuid);
        playlistAward = await coachCubit.markPlaylistEpisodeFinished(
          episode.uuid,
          isLastInQueue: isLastInQueue,
        );

        final streak = (await _streakStore.getInfo()).currentStreak;
        final unlocks = await CoachMilestoneRewards().onEpisodeCompleted(
          episodeId: episode.uuid,
          currentStreak: streak,
        );
        for (final unlock in unlocks) {
          final award = await coachCubit.awardChallengePoints(
            'milestone_${unlock.milestone.id}',
            points: unlock.awardPoints,
          );
          if (!award.granted) continue;
          challengeAwards.add((
            award: award,
            subtitle: AppTexts.coachMilestoneUnlocked(
              AppTexts.coachMilestoneTitle(unlock.milestone.id),
              unlock.awardPoints,
            ),
          ));
        }
      }
    } catch (_) {}

    if (_disposing) return;

    if (mounted) {
      showConfettiCelebration(context, episodeUuid: episode.uuid);
      var pointsAnimShown = false;
      var nextAnimDelayMs = 0;
      final coachState = context.read<CoachCubit>().state;
      final coach = coachState.character;
      final coachName = coachState.displayName;

      void enqueueAward({
        required CoachPointsAward award,
        required String subtitle,
      }) {
        final delayMs = nextAnimDelayMs;
        Future<void> show() async {
          if (!mounted || _disposing) return;
          final shown = showCoachPointsAnimation(
            context,
            award: award,
            coach: coach,
            subtitle: subtitle,
          );
          if (!shown) {
            Toasts.displayToast(subtitle);
          }
        }

        if (delayMs <= 0) {
          unawaited(show());
        } else {
          unawaited(
            Future<void>.delayed(Duration(milliseconds: delayMs), show),
          );
        }
        pointsAnimShown = true;
        nextAnimDelayMs = delayMs + 2200;
      }

      if (listenAward != null && listenAward.granted) {
        enqueueAward(
          award: listenAward,
          subtitle: AppTexts.coachPointsEarnedListen(
            listenAward.points,
            coachName,
          ),
        );
      }
      if (playlistAward != null && playlistAward.granted) {
        enqueueAward(
          award: playlistAward,
          subtitle: AppTexts.coachPointsEarnedPlaylist(
            playlistAward.points,
            coachName,
          ),
        );
      }
      for (final item in challengeAwards) {
        enqueueAward(award: item.award, subtitle: item.subtitle);
      }
      if (!isQuranEpisode(episode)) {
        unawaited(
          _promptCoachReflection(
            episode,
            delayMs: pointsAnimShown
                ? math.max(900, nextAnimDelayMs + 400)
                : 900,
          ),
        );
        unawaited(
          maybePromptClubDiscussion(
            context,
            episode: episode,
            delayMs: pointsAnimShown
                ? math.max(1600, nextAnimDelayMs + 900)
                : 1600,
          ),
        );
      }
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      unawaited(() async {
        final wonIds =
            await ChallengesStore().recordCompletion(uid, episode.uuid);
            unawaited(
              ClubActivity.recordListenIfSuggested(
                episodeId: episode.uuid,
                episodeTitle: episode.title,
              ),
            );
        if (wonIds.isEmpty || !mounted || _disposing) return;
        try {
          final coachCubit = context.read<CoachCubit>();
          final coach = coachCubit.state.character;
          final coachName = coachCubit.state.displayName;
          for (final id in wonIds) {
            final award = await coachCubit.awardChallengePoints('duel_$id');
            if (!award.granted) continue;
            final subtitle = AppTexts.coachPointsEarnedChallenge(
              award.points,
              coachName,
            );
            if (!mounted || _disposing) return;
            final shown = showCoachPointsAnimation(
              context,
              award: award,
              coach: coach,
              subtitle: subtitle,
            );
            if (!shown) Toasts.displayToast(subtitle);
          }
        } catch (_) {}
      }());
      _profileBloc?.add(
        SaveUserCompletedEvent(
          UserProgressModel(
            uid: uid,
            uuid: episode.uuid,
            audioUrl: episode.mediaUrl,
            imageUrl: episode.imageUrl,
            progress: totalSeconds,
            title: episode.title,
          ),
        ),
      );
    }

    if (episode.source == "Published" || isPublishedListenEpisode(episode)) {
      _publishBloc?.add(
        StaticsEvent(
          userId: episode.userId ?? "",
          uuid: episode.uuid,
          field: "completions",
          userID: FirebaseAuth.instance.currentUser?.uid,
          episode: episode,
        ),
      );
    }

    if (isLastInQueue) {
      await audioHandler.stop();
      _progressSaveTimer?.cancel();
    } else {
      // More episodes in queue — keep playing; only this episode finished.
      _progressSaveTimer?.cancel();
    }
  }

  Future<void> _promptCoachReflection(
    EpisodeModel episode, {
    int delayMs = 900,
  }) async {
    if (episode.uuid.isEmpty) return;
    if (!_coachPromptedEpisodes.add(episode.uuid)) return;
    await Future<void>.delayed(Duration(milliseconds: delayMs));
    if (!mounted || _disposing) return;
    await CoachReflectionSheet.openIfNeeded(
      context,
      episode: episode,
      episodeTitle: episode.title,
      sourceName: episode.source ?? '',
    );
  }

  bool _episodeOpensInVideoOverlay(EpisodeModel ep) => VideoOverlay.opensFor(ep);

  void _openDeepLinkedEpisode(EpisodeModel ep) {
    if (_episodeOpensInVideoOverlay(ep)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_canUseContext) return;
        VideoOverlay.show(
          context,
          ep,
          useTelevisionChrome: VideoOverlay.useTelevisionChromeFor(ep),
        );
      });
    } else {
      _onSelectNewPodcast(ep, Duration.zero, []);
    }
  }

  void _onSelectNewPodcast(
    EpisodeModel podcast,
    Duration progress,
    List<EpisodeModel> episodes,
  ) {
    if (isQuranEpisode(podcast)) {
      final premium = _premiumCubit?.unlocksNonCore ?? true;
      podcast = accessibleQuranEpisode(podcast, isPremium: premium);
      episodes = [
        for (final episode in episodes)
          accessibleQuranEpisode(episode, isPremium: premium),
      ];
    }
    final alreadyCurrent =
        currentPodcast?.uuid == podcast.uuid && showMiniPlayer;
    if (alreadyCurrent) {
      _commitNewPodcast(podcast, progress, episodes);
      return;
    }

    // Ads paused while the app is fully free.
    // AdsService.instance.maybeShowInterstitial(
    //   isPremium: _premiumCubit?.state.isPremium ?? false,
    //   onComplete: () {
    //     if (!_canUseContext) return;
    //     _commitNewPodcast(podcast, progress, episodes);
    //   },
    // );
    _commitNewPodcast(podcast, progress, episodes);
  }

  void _commitNewPodcast(
    EpisodeModel podcast,
    Duration progress,
    List<EpisodeModel> episodes,
  ) {
    _lastCompletedEpisodeUuid = null;
    final gen = ++_audioLoadGen;
    _desiredPodcastUuid = podcast.uuid.trim().isEmpty ? null : podcast.uuid.trim();
    var playlist = [
      for (final episode in episodes)
        if (episode.hasPlayableMedia) episode,
    ];
    if (playlist.isEmpty && podcast.hasPlayableMedia) {
      playlist = [podcast];
    }
    final allQuran =
        playlist.isNotEmpty && playlist.every(isQuranEpisode);
    if (isQuranEpisode(podcast) && allQuran && playlist.length <= 1) {
      playlist = allQuranSurahEpisodes(reciter: reciterForEpisode(podcast));
    }
    setState(() {
      currentPodcast = podcast;
      currentPodcastEpisodes = playlist;
      showMiniPlayer = true;
    });

    try {
      final coachCubit = context.read<CoachCubit>();
      if (coachCubit.state.hasActivePlaylist &&
          !coachCubit.isActivePlaylistEpisode(podcast.uuid)) {
        coachCubit.clearActivePlaylist();
      }
    } catch (_) {}

    _recordPublishedViewIfNeeded(podcast);

    unawaited(_handleAudioTransition(podcast, progress.inSeconds, gen: gen));
    _requestSeriesEpisodes(podcast);
  }

  void _recordPublishedViewIfNeeded(EpisodeModel episode) {
    final uuid = episode.uuid.trim();
    if (uuid.isEmpty || uuid == _lastPublishedViewUuid) return;
    if (!isPublishedListenEpisode(episode)) return;
    _lastPublishedViewUuid = uuid;
    if (!_canUseContext) return;
    recordPublishedListenView(context, episode);
  }

  List<EpisodeModel> _seriesEpisodesFor(EpisodeModel episode, HomeState state) {
    List<EpisodeModel> best = [];
    final keys = <String>{
      (episode.userId ?? '').trim(),
      episode.uuid.trim(),
    };
    for (final key in keys) {
      if (key.isEmpty) continue;
      final list = state.podcastEpisodes[key] ?? const <EpisodeModel>[];
      if (list.length > best.length) best = list;
    }
    for (final list in state.podcastEpisodes.values) {
      if (list.any((e) => e.uuid == episode.uuid) && list.length > best.length) {
        best = list;
      }
    }
    return best;
  }

  void _requestSeriesEpisodes(EpisodeModel episode) {
    if (_disposing) return;
    if (isQuranEpisode(episode)) {
      _hydrateQuranQueue(episode);
      return;
    }
    if (currentPodcastEpisodes.where((e) => e.hasPlayableMedia).length > 1) {
      return;
    }
    final key = (episode.userId ?? '').trim().isNotEmpty
        ? episode.userId!.trim()
        : episode.uuid.trim();
    if (key.isEmpty) return;
    _homeBloc?.add(
      GetPodcastEpisodesEvent(uuid: key, page: 1, limit: 25),
    );
  }

  void _hydrateQuranQueue(EpisodeModel episode) {
    final reciter = reciterForEpisode(episode);
    final alreadyThisReciter =
        currentPodcastEpisodes.length >= 114 &&
        currentPodcastEpisodes.any((e) => e.uuid == episode.uuid) &&
        reciterForEpisode(currentPodcastEpisodes.first).id == reciter.id;
    if (alreadyThisReciter) return;
    final all = allQuranSurahEpisodes(reciter: reciter);
    if (!_canUseContext) return;
    setState(() => currentPodcastEpisodes = all);
    // _loadAudio owns the player queue so two reciters never overlap.
  }

  void _syncEpisodesFromHomeState(HomeState state) {
    final current = currentPodcast;
    if (current == null || isQuranEpisode(current)) return;
    try {
      if (context.read<CoachCubit>().state.hasActivePlaylist) return;
    } catch (_) {}
    final desired = (_desiredPodcastUuid ?? '').trim();
    if (desired.isNotEmpty && desired != current.uuid.trim()) return;
    final list = _seriesEpisodesFor(current, state);
    if (list.length <= 1) return;
    if (list.length <= currentPodcastEpisodes.length &&
        currentPodcastEpisodes.any((e) => e.uuid == current.uuid)) {
      return;
    }
    if (!_canUseContext) return;
    setState(() => currentPodcastEpisodes = list);
    unawaited(_growPlaybackQueue(list, current));
  }

  Future<void> _growPlaybackQueue(
    List<EpisodeModel> episodes,
    EpisodeModel current,
  ) async {
    if (!_canUseContext) return;
    final genAtStart = _audioLoadGen;
    final desired = (_desiredPodcastUuid ?? '').trim();
    if (desired.isNotEmpty && desired != current.uuid.trim()) return;

    final playlist = episodes
        .where((e) => e.mediaUrl.trim().isNotEmpty)
        .toList();
    if (playlist.length <= 1) return;
    if (!playlist.any((e) => e.uuid == current.uuid)) return;

    final startIndex = playlist.indexWhere((e) => e.uuid == current.uuid);
    final keepCanonicalOrder = isQuranEpisode(current);
    final ordered = keepCanonicalOrder || startIndex <= 0
        ? playlist
        : [
            ...playlist.sublist(startIndex),
            ...playlist.sublist(0, startIndex),
          ];
    final liveSeconds = audioHandler.player.position.inSeconds;
    var resumeSeconds = liveSeconds > 2
        ? liveSeconds
        : (_lastSavedSeconds > 2 ? _lastSavedSeconds : 0);
    if (resumeSeconds <= 2) {
      final saved = await _progressStore.getProgress(current.uuid);
      if (genAtStart != _audioLoadGen || !_canUseContext) return;
      resumeSeconds = saved?.inSeconds ?? 0;
    }
    if (resumeSeconds > 2) {
      _lastSavedSeconds = resumeSeconds;
    }
    final knownDuration = _trackedDuration;
    final mediaItems = ordered
        .map(
          (e) => _mediaItemForEpisode(
            e,
            progress: e.uuid == current.uuid ? resumeSeconds : 0,
            duration: e.uuid == current.uuid ? knownDuration : null,
          ),
        )
        .toList();
    if (genAtStart != _audioLoadGen || !_canUseContext) return;
    audioHandler.updateQueue(mediaItems);
  }

  Future<void> _handleAudioTransition(
    EpisodeModel newPodcast,
    int progress, {
    bool autoPlay = true,
    int? gen,
  }) async {
    final loadGen = gen ?? ++_audioLoadGen;
    _progressSaveTimer?.cancel();

    final savedProgress = await _progressStore.getProgress(newPodcast.uuid);
    if (loadGen != _audioLoadGen || !_canUseContext) return;

    final int startProgress = (progress > (savedProgress?.inSeconds ?? 0))
        ? progress
        : (savedProgress?.inSeconds ?? 0);
    if (startProgress > 0) {
      _lastSavedSeconds = startProgress;
    }

    await _loadAudio(
      newPodcast,
      progress: startProgress,
      autoPlay: autoPlay,
      gen: loadGen,
    );

    if (loadGen != _audioLoadGen || !_canUseContext) return;
    if (autoPlay) {
      _saveProgress(newPodcast, Duration(seconds: startProgress));
    }
  }

  MediaItem _mediaItemForEpisode(
    EpisodeModel episode, {
    int progress = 0,
    Duration? duration,
  }) {
    return OfflinePlayback.mediaItemFor(
      episode,
      _offlineLibrary,
      progress: progress,
      duration: duration,
    );
  }

  bool get _canUseContext => !_disposing && context.mounted;

  Future<void> _loadAudio(
    EpisodeModel podcast, {
    int progress = 0,
    bool autoPlay = true,
    int? gen,
  }) async {
    final loadGen = gen ?? ++_audioLoadGen;
    try {
      await audioHandler.stopEngine();
      if (loadGen != _audioLoadGen || !_canUseContext) return;

      final playlist = currentPodcastEpisodes
          .where((e) => e.mediaUrl.trim().isNotEmpty)
          .toList();
      final usePlaylist =
          playlist.length > 1 && playlist.any((e) => e.uuid == podcast.uuid);

      if (usePlaylist) {
        final startIndex = playlist.indexWhere((e) => e.uuid == podcast.uuid);
        final keepCanonicalOrder = isQuranEpisode(podcast);
        final ordered = keepCanonicalOrder || startIndex <= 0
            ? playlist
            : [
                ...playlist.sublist(startIndex),
                ...playlist.sublist(0, startIndex),
              ];
        final knownDuration = _trackedDuration;
        final mediaItems = ordered
            .map(
              (e) => _mediaItemForEpisode(
                e,
                progress: e.uuid == podcast.uuid ? progress : 0,
                duration: e.uuid == podcast.uuid ? knownDuration : null,
              ),
            )
            .toList();

        final vol = autoPlay ? await SystemVolume.getVolume() : 1.0;
        final canAutoPlay = autoPlay && vol > 0.0;
        final playIndex = keepCanonicalOrder
            ? (startIndex < 0 ? 0 : startIndex)
            : 0;

        if (loadGen != _audioLoadGen || !_canUseContext) return;
        await audioHandler.replaceQueue(
          mediaItems,
          initialIndex: playIndex,
          initialPosition: Duration(seconds: progress),
          play: canAutoPlay,
        );
        if (loadGen != _audioLoadGen || !_canUseContext) return;

        if (canAutoPlay) {
          _startProgressSaving(podcast.uuid);
        } else if (autoPlay) {
          Toasts.displayToast(AppTexts.maxVolume, backGround: Colors.orange);
        }
        return;
      }

      if (!_canUseContext) return;
      final mediaItem = _mediaItemForEpisode(
        podcast,
        progress: progress,
        duration: _trackedDuration,
      );
      final vol = autoPlay ? await SystemVolume.getVolume() : 1.0;
      if (loadGen != _audioLoadGen || !_canUseContext) return;
      final canPlay = autoPlay && vol > 0.0;
      await audioHandler.replaceQueue(
        [mediaItem],
        initialIndex: 0,
        initialPosition: Duration(seconds: progress),
        play: canPlay,
      );
      if (loadGen != _audioLoadGen || !_canUseContext) return;
      if (canPlay) {
        _startProgressSaving(podcast.uuid);
      } else if (autoPlay) {
        Toasts.displayToast(AppTexts.maxVolume, backGround: Colors.orange);
      }
    } catch (e) {
      if (loadGen != _audioLoadGen || !_canUseContext) return;
      Toasts.displayToast(
        AppTexts.problemLoadingPodcast,
        backGround: Colors.red,
      );
    }
  }

  void _toggleMiniPlayerPlayback() async {
    final playing = audioHandler.playbackState.value.playing;
    if (playing) {
      await audioHandler.pause();
      _progressSaveTimer?.cancel();
      final episode = currentPodcast ?? _activeHandlerEpisode();
      if (episode != null && episode.uuid.isNotEmpty) {
        _saveProgress(episode, audioHandler.playbackState.value.position);
      }
    } else {
      final vol = await SystemVolume.getVolume();
      if (vol <= 0.0) {
        Toasts.displayToast(AppTexts.maxVolume, backGround: Colors.orange);
        return;
      }
      await audioHandler.play();
      final episode = currentPodcast ?? _activeHandlerEpisode();
      if (episode != null && episode.uuid.isNotEmpty) {
        if (currentPodcast == null && _canUseContext) {
          setState(() => currentPodcast = episode);
        }
        _startProgressSaving(episode.uuid);
      }
    }
  }

  void _maybeRecordListeningStreak(Duration position) {
    if (_streakRecordedThisSession || position.inSeconds < 60) return;
    _streakRecordedThisSession = true;
    _streakStore.recordListening();
  }

  void _startProgressSaving(String episodeId) {
    _progressSaveTimer?.cancel();
    _progressKickoffTimer?.cancel();
    _progressKickoffTimer = Timer(const Duration(seconds: 5), () {
      if (_disposing || currentPodcast?.uuid != episodeId) return;
      final episode = currentPodcast;
      if (episode == null) return;
      final position = audioHandler.playbackState.value.position;
      if (position.inSeconds > 0) {
        _saveProgress(episode, position);
      }
    });
    _progressSaveTimer = Timer.periodic(const Duration(seconds: 25), (_) async {
      if (_disposing || currentPodcast == null) return;

      final position = audioHandler.playbackState.value.position;
      if (position.inSeconds > 0 &&
          (position.inSeconds - _lastSavedSeconds).abs() > 10) {
        await _progressStore.saveProgress(episodeId, position);
        if (_disposing) return;
        final ep = currentPodcast;
        if (ep != null) {
          _saveProgress(ep, position);
        }
      }
    });
  }

  Duration? _currentAudioDuration() {
    final fromPlayer = audioHandler.player.duration;
    if (fromPlayer != null && fromPlayer.inMilliseconds > 0) {
      return fromPlayer;
    }
    final fromMedia = audioHandler.mediaItem.value?.duration;
    if (fromMedia != null && fromMedia.inMilliseconds > 0) {
      return fromMedia;
    }
    return null;
  }

  void _saveProgress(EpisodeModel podcast, Duration position) {
    // A reopen can report a few seconds at the start before the saved
    // position is applied. Keep the longer position.
    if (position.inSeconds < 8 &&
        _lastSavedSeconds > 20 &&
        audioHandler.player.position.inSeconds < 8) {
      return;
    }
    _lastSavedSeconds = position.inSeconds;
    _trackedDuration = _currentAudioDuration();
    _progressStore.saveProgress(podcast.uuid, position);
    if (!_disposing) {
      _maybeRecordListeningStreak(position);
      unawaited(
        ListeningMinutesStore.instance.recordPosition(
          podcast.uuid,
          position.inSeconds,
        ),
      );
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final home = _homeBloc;
    final profile = _profileBloc;
    if (home != null && profile != null) {
      home.add(
        SaveLastListenEvent(
          uid: uid,
          progress: position,
          episodeModel: podcast,
          duration: _currentAudioDuration(),
        ),
      );
      profile.add(
        SaveUserProgressEvent(
          UserProgressModel(
            uid: uid,
            title: podcast.title,
            progress: position.inSeconds,
            imageUrl: podcast.imageUrl,
            audioUrl: podcast.mediaUrl,
            uuid: podcast.uuid,
          ),
        ),
      );
    } else {
      unawaited(_persistListenProgressRemote(uid, podcast, position));
    }

    if (!_disposing && context.mounted) {
      _maybeFinishFromPosition(podcast, position);
    }
  }

  Future<void> _persistListenProgressRemote(
    String uid,
    EpisodeModel podcast,
    Duration position,
  ) async {
    if (!podcast.hasPlayableMedia || podcast.title.trim().isEmpty) return;
    try {
      await sl<SaveLastListenUseCase>().call(
        uid,
        position,
        podcast,
        duration: _currentAudioDuration(),
      );
      await sl<SaveUserProgressUseCase>().call(
        UserProgressModel(
          uid: uid,
          title: podcast.title,
          progress: position.inSeconds,
          imageUrl: podcast.imageUrl,
          audioUrl: podcast.mediaUrl,
          uuid: podcast.uuid,
        ),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: theme.scaffoldBackgroundColor,
      body: MultiBlocListener(
        listeners: [
          BlocListener<HomeBloc, HomeState>(
            listener: (context, state) async {
              if (state.deepState == RequestState.loaded &&
                  state.deepEpisode != null) {
                final targetId = _deeplinkEpisodeId;
                if (targetId == null) {
                  _lastHandledEpisodeId = null;
                } else if (state.deepEpisode!.uuid == targetId) {
                  if (state.deepEpisode!.uuid != _lastHandledEpisodeId) {
                    _lastHandledEpisodeId = state.deepEpisode!.uuid;
                    _openDeepLinkedEpisode(state.deepEpisode!);
                  }
                }
              }

              if (state.deepState == RequestState.error) {
                final targetId = _deeplinkEpisodeId;
                if (targetId != null &&
                    _lastUnavailableToastId != targetId) {
                  _lastUnavailableToastId = targetId;
                  Toasts.displayToast(AppTexts.episodeUnavailable);
                }
              }

              if (currentPodcast != null) {
                _syncEpisodesFromHomeState(state);
              }

              if (state.lastListenState == RequestState.loaded &&
                  state.lastListenEntity != null) {
                if (currentPodcast == null) {
                  // Prefer a live audio session over a stale/empty last-listen stub.
                  final live = _activeHandlerEpisode();
                  if (live != null) {
                    _syncFromAudioHandler(revealMiniPlayer: true);
                    return;
                  }

                  final lastEpisode = state.lastListenEntity!.episodeModel;
                  final position = state.lastListenEntity!.position;
                  final knownDuration = state.lastListenEntity!.duration;

                  if (!lastEpisode.hasPlayableMedia) {
                    return;
                  }

                  if (knownDuration != null &&
                      knownDuration.inMilliseconds > 0) {
                    _trackedDuration = knownDuration;
                  }
                  if (position.inSeconds > 2) {
                    _lastSavedSeconds = position.inSeconds;
                  }

                  setState(() {
                    currentPodcast = lastEpisode;
                    showMiniPlayer = true;
                  });

                  final gen = ++_audioLoadGen;
                  _desiredPodcastUuid = lastEpisode.uuid.trim().isEmpty
                      ? null
                      : lastEpisode.uuid.trim();
                  unawaited(
                    _handleAudioTransition(
                      lastEpisode,
                      position.inSeconds,
                      autoPlay: false,
                      gen: gen,
                    ),
                  );
                  _requestSeriesEpisodes(lastEpisode);
                }
              }
            },
          ),
        ],
        child: Stack(
          children: [
            IndexedStack(
              index: currentIndex,
              children: [
                _tabSlot(0),
                _tabSlot(1),
                _tabSlot(2),
                _tabSlot(3),
                _tabSlot(4),
              ],
            ),
            if (showMiniPlayer && currentPodcast != null)
              MiniPlayer(
                podcast: currentPodcast!,
                togglePlayback: _toggleMiniPlayerPlayback,
                bottomPadding: bottomPadding,
                height: screenHeight * 0.25,
                onHide: () => setState(() => showMiniPlayer = false),
                episodes: currentPodcastEpisodes,
                source: currentPodcast!.source ?? "Podcast",
              ),
            _buildBottomNavigation(context, bottomPadding),
            if (!showMiniPlayer) _buildFloatingPlayButton(context),
          ],
        ),
      ),
    );
  }

  Offset _defaultFabOffset(Size size, EdgeInsets padding) {
    final navClearance = ListenerBottomNavBar.clearance(padding.bottom);
    return Offset(
      size.width - _fabSize - _fabEdge - padding.right,
      size.height - navClearance - _fabSize - _fabEdge,
    );
  }

  Offset _clampFabOffset(Offset offset, Size size, EdgeInsets padding) {
    final navClearance = ListenerBottomNavBar.clearance(padding.bottom);
    final minX = padding.left + _fabEdge;
    final maxX = size.width - _fabSize - _fabEdge - padding.right;
    final minY = padding.top + _fabEdge;
    final maxY = size.height - navClearance - _fabSize - _fabEdge;
    return Offset(
      offset.dx.clamp(minX, math.max(minX, maxX)),
      offset.dy.clamp(minY, math.max(minY, maxY)),
    );
  }

  Widget _buildFloatingPlayButton(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final defaultOffset = _defaultFabOffset(size, padding);
    final pos = _clampFabOffset(_fabOffset ?? defaultOffset, size, padding);

    return Positioned(
      left: pos.dx,
      top: pos.dy,
      width: _fabSize,
      height: _fabSize,
      child: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, state) {
          final isLoadingPodcast =
              state.lastListenState == RequestState.loading &&
              state.lastListenEntity == null;

          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              _fabPointerStart = event.position;
              _fabOffsetAtPointerDown = pos;
              _fabDidDrag = false;
            },
            onPointerMove: (event) {
              final start = _fabPointerStart;
              if (start == null) return;
              final delta = event.position - start;
              if (!_fabDidDrag && delta.distance < _fabDragSlop) return;
              _fabDidDrag = true;
              setState(() {
                _fabOffset = _clampFabOffset(
                  (_fabOffsetAtPointerDown ?? defaultOffset) + delta,
                  size,
                  padding,
                );
              });
            },
            onPointerUp: (_) {
              final wasDrag = _fabDidDrag;
              _fabPointerStart = null;
              _fabOffsetAtPointerDown = null;
              _fabDidDrag = false;
              if (wasDrag || isLoadingPodcast) return;
              _onFloatingPlayPressed(context, state);
            },
            onPointerCancel: (_) {
              _fabPointerStart = null;
              _fabOffsetAtPointerDown = null;
              _fabDidDrag = false;
            },
            child: Material(
              elevation: 0,
              shape: const CircleBorder(),
              color: Colors.transparent,
              clipBehavior: Clip.antiAlias,
              child: Ink(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.primary2],
                  ),
                ),
                child: SizedBox(
                  width: _fabSize,
                  height: _fabSize,
                  child: Center(
                    child: isLoadingPodcast
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.all(13),
                            child: Image.asset(
                              AppImages.headphones,
                              fit: BoxFit.contain,
                              color: Colors.white,
                              colorBlendMode: BlendMode.srcIn,
                              filterQuality: FilterQuality.medium,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _onFloatingPlayPressed(
    BuildContext context,
    HomeState state,
  ) async {
    // 1) Re-open current session if UI already has an episode.
    if (currentPodcast != null && currentPodcast!.hasPlayableMedia) {
      setState(() => showMiniPlayer = true);
      final activeUuid = audioHandler.mediaItem.value?.extras?['uuid'];
      if (activeUuid != currentPodcast!.uuid) {
        final savedProgress = await _progressStore.getProgress(
          currentPodcast!.uuid,
        );
        if (!_canUseContext) return;
        final gen = ++_audioLoadGen;
        _desiredPodcastUuid = currentPodcast!.uuid.trim();
        unawaited(
          _loadAudio(
            currentPodcast!,
            progress: savedProgress?.inSeconds ?? 0,
            gen: gen,
          ),
        );
      }
      return;
    }

    // 2) Audio may still be loaded/playing after a UI rebuild.
    final live = _activeHandlerEpisode();
    if (live != null) {
      setState(() {
        currentPodcast = live;
        showMiniPlayer = true;
      });
      return;
    }

    final lastEpisode = state.lastListenEntity?.episodeModel;
    final remoteProgress = state.lastListenEntity?.position;

    if (lastEpisode != null && lastEpisode.hasPlayableMedia) {
      final localProgress = await _progressStore.getProgress(lastEpisode.uuid);

      int finalProgressSeconds = 0;
      if (localProgress != null && remoteProgress != null) {
        finalProgressSeconds =
            localProgress.inSeconds > remoteProgress.inSeconds
            ? localProgress.inSeconds
            : remoteProgress.inSeconds;
      } else {
        finalProgressSeconds =
            localProgress?.inSeconds ?? remoteProgress?.inSeconds ?? 0;
      }

      if (!context.mounted) return;

      setState(() {
        showMiniPlayer = true;
        currentPodcast = lastEpisode;
      });

      _profileBloc?.add(
        GetPodcastEpisodeByUuid(lastEpisode.uuid),
      );

      final gen = ++_audioLoadGen;
      _desiredPodcastUuid = lastEpisode.uuid.trim();
      unawaited(
        _loadAudio(
          lastEpisode,
          progress: finalProgressSeconds,
          gen: gen,
        ),
      );
      _requestSeriesEpisodes(lastEpisode);
    } else {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
    }
  }

  Widget _buildBottomNavigation(BuildContext context, double bottomPadding) {
    return ListenerBottomNavBar(
      currentIndex: currentIndex,
      onChanged: changeTap,
      bottomPadding: bottomPadding,
    );
  }
}
