import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/listening_streak_store.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/utils/system_volume.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/pages/audio_books_tab.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/pages/published_tab.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/screens/fav_screen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page.dart';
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

  const MainScreenListener({
    super.key,
    required this.categories,
    this.episodeId,
    this.type,
    this.channelId,
  });

  @override
  State<MainScreenListener> createState() => _MainScreenListenerState();
}

class _MainScreenListenerState extends State<MainScreenListener>
    with SingleTickerProviderStateMixin {
  final List<bool> _tabEverOpened = [true, false, false, false, false];
  final List<Widget?> _tabPageCache = List<Widget?>.filled(5, null);

  int currentIndex = 0;

  bool showMiniPlayer = false;
  EpisodeModel? currentPodcast;
  List<EpisodeModel> currentPodcastEpisodes = [];
  Timer? _progressSaveTimer;
  StreamSubscription<PlaybackState>? _playbackStateSub;
  StreamSubscription<MediaItem?>? _mediaItemSub;
  String? _lastHandledEpisodeId;
  String? _lastCompletedEpisodeUuid;

  int _lastSavedSeconds = -1;
  bool _streakRecordedThisSession = false;

  final PodcastProgressStore _progressStore = PodcastProgressStore();
  final ListeningStreakStore _streakStore = ListeningStreakStore();

  String? get _deeplinkEpisodeId {
    final id = widget.episodeId?.trim();
    if (id == null || id.isEmpty) return null;
    return id;
  }

  @override
  void initState() {
    super.initState();

    _listenToAudioHandler();
    _listenToActiveEpisodeChanges();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      // Restore episode state if audio is already active (e.g. after rebuild).
      // Only auto-reveal the mini player when something is actually playing.
      _syncFromAudioHandler(
        revealMiniPlayer: audioHandler.playbackState.value.playing,
      );

      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        context.read<HomeBloc>().add(GetLastListenEvent(uid: uid));
      }

      final deepId = _deeplinkEpisodeId;
      if (deepId != null) {
        context.read<HomeBloc>().add(
          GetPodcastDeepEvent(
            uuid: deepId,
            type: widget.type ?? "",
            channelId: widget.channelId ?? "",
          ),
        );
      }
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
      context.read<HomeBloc>().add(
        GetPodcastDeepEvent(
          uuid: newId,
          type: widget.type ?? "",
          channelId: widget.channelId ?? "",
        ),
      );
    }
  }

  @override
  void dispose() {
    _progressSaveTimer?.cancel();
    _playbackStateSub?.cancel();
    _mediaItemSub?.cancel();
    super.dispose();
  }

  void changeTap(int index) {
    if (index == currentIndex) return;
    setState(() {
      currentIndex = index;
      _tabEverOpened[index] = true;
    });
  }

  Widget _tabSlot(int index) {
    if (!_tabEverOpened[index]) return const SizedBox.shrink();
    return _tabPageCache[index] ??= _buildPage(index);
  }

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return PodcastHomePageAllCategories(
          onSelectNew: _onSelectNewPodcast,
          favedCats: widget.categories,
        );
      case 1:
        return PublishedTab(
          onSelectNew: _onSelectNewPodcast,
          onComplete: (episode, _) => _onEpisodeFinished(
                episode,
                audioHandler.playbackState.value,
                stopPlayback: true,
              ),
        );
      case 2:
        return QuranTab(onSelectNew: _onSelectNewPodcast);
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
      if (state.processingState != AudioProcessingState.completed) return;
      final episode = _resolveFinishedEpisode(state);
      if (episode == null) return;
      await _onEpisodeFinished(episode, state);
    });
  }

  void _listenToActiveEpisodeChanges() {
    _mediaItemSub = audioHandler.mediaItem.listen((item) {
      if (!mounted || item == null) return;
      _syncFromAudioHandler(item: item);
    });
  }

  /// Keep local UI state aligned with the background [audioHandler] session.
  /// MainScreen can be recreated while audio keeps playing, which used to leave
  /// [currentPodcast] null and show a false "select something first" toast.
  void _syncFromAudioHandler({
    MediaItem? item,
    bool revealMiniPlayer = false,
  }) {
    final active = item ?? audioHandler.mediaItem.value;
    if (active == null) return;

    final mediaUrl = active.id.trim();
    if (mediaUrl.isEmpty) return;

    final uuid = (active.extras?['uuid'] as String?)?.trim() ?? '';
    final resolved = (uuid.isNotEmpty ? _findEpisodeByUuid(uuid) : null) ??
        _episodeFromMediaItem(active);

    if (!resolved.hasPlayableMedia && mediaUrl.isEmpty) return;

    final episode = resolved.hasPlayableMedia
        ? resolved
        : resolved.copyWith(mediaUrl: mediaUrl);

    final playing = audioHandler.playbackState.value.playing;
    final shouldReveal = revealMiniPlayer || playing;
    final unchanged = currentPodcast?.uuid == episode.uuid &&
        currentPodcast?.mediaUrl == episode.mediaUrl &&
        (!shouldReveal || showMiniPlayer);

    if (unchanged) {
      if (playing && episode.uuid.isNotEmpty) {
        _startProgressSaving(episode.uuid);
      }
      return;
    }

    setState(() {
      currentPodcast = episode;
      if (shouldReveal) showMiniPlayer = true;
    });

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
      mediaUrl: item.id,
      imageUrl: item.artUri?.toString() ?? '',
      source: item.extras?['source'] as String?,
      userId: item.extras?['userId'] as String?,
      contentType: contentType,
    );
  }

  bool _hasNextEpisodeInQueue(PlaybackState state) {
    final queue = audioHandler.queue.value;
    if (queue.length <= 1) return false;
    final index = state.queueIndex ?? audioHandler.player.currentIndex;
    if (index == null) return false;
    return index < queue.length - 1;
  }

  /// Called when a single episode ends — not when an entire series/queue is done.
  Future<void> _onEpisodeFinished(
    EpisodeModel episode,
    PlaybackState state, {
    bool stopPlayback = false,
  }) async {
    if (_lastCompletedEpisodeUuid == episode.uuid) return;
    _lastCompletedEpisodeUuid = episode.uuid;

    final duration = audioHandler.mediaItem.value?.duration;
    final totalSeconds = duration?.inSeconds ?? 0;
    final isLastInQueue =
        stopPlayback || !_hasNextEpisodeInQueue(state);

    await _progressStore.saveProgress(
      episode.uuid,
      Duration.zero,
      isCompleted: true,
    );
    await _streakStore.recordListening();
    _streakRecordedThisSession = true;

    if (!mounted) return;

    showConfettiCelebration(context, episodeUuid: episode.uuid);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      context.read<ProfileBloc>().add(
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

    if (episode.source == "Published") {
      context.read<PublishBloc>().add(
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

  bool _episodeOpensInVideoOverlay(EpisodeModel ep) {
    if (ep.contentType == ContentType.youtube) {
      return true;
    }
    final u = ep.mediaUrl.toLowerCase();
    return u.contains('youtube.com') || u.contains('youtu.be');
  }

  void _openDeepLinkedEpisode(EpisodeModel ep) {
    if (_episodeOpensInVideoOverlay(ep)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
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
    _lastCompletedEpisodeUuid = null;
    setState(() {
      currentPodcast = podcast;
      currentPodcastEpisodes = episodes;
      showMiniPlayer = true;
    });

    _handleAudioTransition(podcast, progress.inSeconds);
  }

  Future<void> _handleAudioTransition(
    EpisodeModel newPodcast,
    int progress, {
    bool autoPlay = true,
  }) async {
    _progressSaveTimer?.cancel();

    final savedProgress = await _progressStore.getProgress(newPodcast.uuid);
    final int startProgress = (progress > (savedProgress?.inSeconds ?? 0))
        ? progress
        : (savedProgress?.inSeconds ?? 0);

    _loadAudio(newPodcast, progress: startProgress, autoPlay: autoPlay);

    if (startProgress > 0 && autoPlay) {
      _saveProgress(newPodcast, Duration(seconds: startProgress));
    }
  }

  void _loadAudio(
    EpisodeModel podcast, {
    int progress = 0,
    bool autoPlay = true,
  }) async {
    try {
      final mediaItem = MediaItem(
        id: podcast.mediaUrl,
        album: "Listen",
        title: podcast.title,
        artUri: () {
          final raw = podcast.imageUrl.trim();
          if (raw.isEmpty) return null;
          final optimized = NetworkImageUrlOptimizer.optimize(
            raw,
            NetworkImagePreset.thumb,
          );
          return Uri.tryParse(optimized);
        }(),
        displayDescription: podcast.description,
        extras: {
          'uuid': podcast.uuid,
          'progress': progress,
          'contentType': podcast.contentType.name,
          'userId': podcast.userId,
          'source': podcast.source,
        },
      );

      if (autoPlay) {
        final vol = await SystemVolume.getVolume();
        if (vol > 0.0) {
          await audioHandler.updateMediaItem(mediaItem);
          _startProgressSaving(podcast.uuid);
        } else {
          await audioHandler.setMediaItemWithoutPlay(mediaItem);
          Toasts.displayToast(AppTexts.maxVolume, backGround: Colors.orange);
        }
      } else {
        await audioHandler.setMediaItemWithoutPlay(mediaItem);
      }
    } catch (e) {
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
    } else {
      final vol = await SystemVolume.getVolume();
      if (vol <= 0.0) {
        Toasts.displayToast(AppTexts.maxVolume, backGround: Colors.orange);
        return;
      }
      await audioHandler.play();
      final episode = currentPodcast ?? _activeHandlerEpisode();
      if (episode != null && episode.uuid.isNotEmpty) {
        if (currentPodcast == null) {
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
    _progressSaveTimer = Timer.periodic(const Duration(seconds: 25), (_) async {
      if (currentPodcast == null) return;

      final position = audioHandler.playbackState.value.position;
      if (position.inSeconds > 0 &&
          (position.inSeconds - _lastSavedSeconds).abs() > 10) {
        await _progressStore.saveProgress(episodeId, position);
        if (mounted) {
          final ep = currentPodcast;
          if (ep != null) {
            _saveProgress(ep, position);
          }
        }
      }
    });
  }

  void _saveProgress(EpisodeModel podcast, Duration position) {
    _lastSavedSeconds = position.inSeconds;
    _progressStore.saveProgress(podcast.uuid, position);
    _maybeRecordListeningStreak(position);

    if (!mounted) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    context.read<HomeBloc>().add(
      SaveLastListenEvent(uid: uid, progress: position, episodeModel: podcast),
    );

    context.read<ProfileBloc>().add(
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

                  if (!lastEpisode.hasPlayableMedia) {
                    return;
                  }

                  setState(() {
                    currentPodcast = lastEpisode;
                    showMiniPlayer = true;
                  });

                  _handleAudioTransition(
                    lastEpisode,
                    position.inSeconds,
                    autoPlay: false,
                  );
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
                height: screenHeight * 0.2,
                onHide: () => setState(() => showMiniPlayer = false),
                episodes: currentPodcastEpisodes,
                source: currentPodcast!.source ?? "Podcast",
              ),
            _buildBottomNavigation(context, bottomPadding),
          ],
        ),
      ),
      floatingActionButton: showMiniPlayer
          ? null
          : _buildFloatingPlayButton(context),
    );
  }

  Widget _buildFloatingPlayButton(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        final isLoadingPodcast =
            state.lastListenState == RequestState.loading &&
            state.lastListenEntity == null;

        return Padding(
          padding: EdgeInsets.only(
            bottom: ListenerBottomNavBar.clearance(
              MediaQuery.of(context).padding.bottom,
            ),
          ),
          child: FloatingActionButton.extended(
            shape: const CircleBorder(
              side: BorderSide(color: Colors.black, width: 1.5),
            ),
            backgroundColor: AppColors.primary.withValues(alpha: 0.4),
            label: isLoadingPodcast
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : ClipOval(
                    child: Image.asset(
                      AppImages.headphones,
                      width: 50,
                      height: 50,
                    ),
                  ),
            onPressed: isLoadingPodcast
                ? null
                : () async {
                    // 1) Re-open current session if UI already has an episode.
                    if (currentPodcast != null &&
                        currentPodcast!.hasPlayableMedia) {
                      setState(() => showMiniPlayer = true);
                      final activeUuid =
                          audioHandler.mediaItem.value?.extras?['uuid'];
                      if (activeUuid != currentPodcast!.uuid) {
                        final savedProgress = await _progressStore.getProgress(
                          currentPodcast!.uuid,
                        );
                        _loadAudio(
                          currentPodcast!,
                          progress: savedProgress?.inSeconds ?? 0,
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
                      final localProgress = await _progressStore.getProgress(
                        lastEpisode.uuid,
                      );

                      int finalProgressSeconds = 0;
                      if (localProgress != null && remoteProgress != null) {
                        finalProgressSeconds =
                            localProgress.inSeconds > remoteProgress.inSeconds
                            ? localProgress.inSeconds
                            : remoteProgress.inSeconds;
                      } else {
                        finalProgressSeconds =
                            localProgress?.inSeconds ??
                            remoteProgress?.inSeconds ??
                            0;
                      }

                      if (!context.mounted) return;

                      setState(() {
                        showMiniPlayer = true;
                        currentPodcast = lastEpisode;
                      });

                      context.read<ProfileBloc>().add(
                        GetPodcastEpisodeByUuid(lastEpisode.uuid),
                      );

                      _loadAudio(lastEpisode, progress: finalProgressSeconds);
                    } else {
                      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
                    }
                  },
          ),
        );
      },
    );
  }

  Widget _buildBottomNavigation(BuildContext context, double bottomPadding) {
    return ListenerBottomNavBar(
      currentIndex: currentIndex,
      onChanged: changeTap,
      bottomPadding: bottomPadding,
    );
  }
}
