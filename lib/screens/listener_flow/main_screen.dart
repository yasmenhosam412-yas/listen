import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/pages/audio_books_tab.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/pages/published_tab.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/screens/fav_screen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/profile_page.dart';
import '../../core/widgets/mini_player.dart';
import '../../core/widgets/nav_shape.dart';
import '../../main.dart';
import 'user_home_tab/presentation/screens/expanded_player.dart';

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
  late final List<Widget> _pages;
  int currentIndex = 0;

  bool showMiniPlayer = false;
  EpisodeModel? currentPodcast;
  List<EpisodeModel> currentPodcastEpisodes = [];
  Timer? _progressSaveTimer;
  StreamSubscription<PlaybackState>? _playbackStateSub;
  String? _lastHandledEpisodeId;

  final PodcastProgressStore _progressStore = PodcastProgressStore();

  @override
  void initState() {
    super.initState();

    _initializePages();
    _listenToAudioHandler();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeBloc>().add(
        GetLastListenEvent(uid: FirebaseAuth.instance.currentUser!.uid),
      );

      if (widget.episodeId != null) {
        debugPrint(
          "MainScreenListener: Fetching episode by deep link: ${widget.episodeId}",
        );
        context.read<HomeBloc>().add(
          GetPodcastDeepEvent(
            uuid: widget.episodeId!,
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
    if (widget.episodeId != null && widget.episodeId != oldWidget.episodeId) {
      debugPrint("MainScreenListener: Episode ID updated: ${widget.episodeId}");
      context.read<HomeBloc>().add(
        GetPodcastDeepEvent(
          uuid: widget.episodeId!,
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
    super.dispose();
  }

  void changeTap(int index) => setState(() => currentIndex = index);

  void _listenToAudioHandler() {
    _playbackStateSub = audioHandler.playbackState.listen((state) async {
      if (state.processingState == AudioProcessingState.completed &&
          currentPodcast != null) {
        final duration = audioHandler.mediaItem.value?.duration;
        final totalSeconds = duration?.inSeconds ?? 0;

        await audioHandler.stop();
        _progressSaveTimer?.cancel();
        await _progressStore.saveProgress(
          currentPodcast!.uuid,
          Duration.zero,
          isCompleted: true,
        );

        if (!mounted) return;

        context.read<ProfileBloc>().add(
          SaveUserCompletedEvent(
            UserProgressModel(
              uid: FirebaseAuth.instance.currentUser!.uid,
              uuid: currentPodcast!.uuid,
              audioUrl: currentPodcast!.mediaUrl,
              imageUrl: currentPodcast!.imageUrl,
              progress: totalSeconds,
              title: currentPodcast!.title,
            ),
          ),
        );

        if (currentPodcast?.source == "Published") {
          context.read<PublishBloc>().add(
            StaticsEvent(
              userId: currentPodcast!.userId ?? "",
              uuid: currentPodcast!.uuid,
              field: "completions",
            ),
          );
        }
      }
    });
  }

  void _initializePages() {
    _pages = [
      PodcastHomePageAllCategories(
        onSelectNew: (episode, progress, episodes) =>
            _onSelectNewPodcast(episode, progress, episodes),
        favedCats: widget.categories,
      ),
      PublishedTab(
        onSelectNew: (episode, progress, episodes) =>
            _onSelectNewPodcast(episode, progress, episodes),
        onComplete: (EpisodeModel episode, int progress) {
          context.read<PublishBloc>().add(
            StaticsEvent(
              userId: episode.userId ?? "",
              uuid: episode.uuid,
              field: "completions",
            ),
          );
        },
      ),
      QuranTab(
        onSelectNew:
            (
              EpisodeModel episode,
              Duration duration,
              List<EpisodeModel> episodes,
            ) {
              _onSelectNewPodcast(episode, duration, episodes);
            },
      ),
      FavScreen(
        onSelectNew: (episode, progress, episodes) =>
            _onSelectNewPodcast(episode, progress, episodes),
      ),
      ListenerProfilePage(
        onSelectNew: (episode, progress, episodes) =>
            _onSelectNewPodcast(episode, progress, episodes),
      ),
    ];
  }

  void _onSelectNewPodcast(
    EpisodeModel podcast,
    Duration progress,
    List<EpisodeModel> episodes,
  ) {
    setState(() {
      currentPodcast = podcast;
      currentPodcastEpisodes = episodes;
      showMiniPlayer = true;
    });

    _handleAudioTransition(podcast, progress.inSeconds);
  }

  Future<void> _handleAudioTransition(
    EpisodeModel newPodcast,
    int progress,
  ) async {
    _progressSaveTimer?.cancel();

    final savedProgress = await _progressStore.getProgress(newPodcast.uuid);
    final int startProgress = (progress > (savedProgress?.inSeconds ?? 0))
        ? progress
        : (savedProgress?.inSeconds ?? 0);

    _loadAndPlayAudio(newPodcast, progress: startProgress);

    if (startProgress > 0) {
      _saveProgress(newPodcast, Duration(seconds: startProgress));
    }
  }

  void _loadAndPlayAudio(EpisodeModel podcast, {int progress = 0}) {
    try {
      final mediaItem = MediaItem(
        id: podcast.mediaUrl,
        album: "Listen",
        title: podcast.title,
        artUri: podcast.imageUrl.isNotEmpty
            ? Uri.tryParse(podcast.imageUrl)
            : null,
        displayDescription: podcast.description,
        extras: {
          'uuid': podcast.uuid,
          'progress': progress,
          'contentType': podcast.contentType.name,
          'userId': podcast.userId,
        },
      );

      audioHandler.updateMediaItem(mediaItem);
      audioHandler.play();

      _startProgressSaving(podcast.uuid);
    } catch (e) {
      Toasts.displayToast("Problem loading podcast", backGround: Colors.red);
    }
  }

  void _toggleMiniPlayerPlayback() async {
    final playing = audioHandler.playbackState.value.playing;
    if (playing) {
      await audioHandler.pause();
      _progressSaveTimer?.cancel();
    } else {
      await audioHandler.play();
      if (currentPodcast != null) {
        _startProgressSaving(currentPodcast!.uuid);
      }
    }
  }

  void _startProgressSaving(String episodeId) {
    _progressSaveTimer?.cancel();
    _progressSaveTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (currentPodcast == null) return;

      final position = audioHandler.playbackState.value.position;
      if (position.inSeconds > 0) {
        await _progressStore.saveProgress(episodeId, position);
        _saveProgress(currentPodcast!, position);
      }
    });
  }

  void _saveProgress(EpisodeModel podcast, Duration position) {
    _progressStore.saveProgress(podcast.uuid, position);

    context.read<HomeBloc>().add(
      SaveLastListenEvent(
        uid: FirebaseAuth.instance.currentUser!.uid,
        progress: position,
        episodeModel: podcast,
      ),
    );

    context.read<ProfileBloc>().add(
      SaveUserProgressEvent(
        UserProgressModel(
          uid: FirebaseAuth.instance.currentUser!.uid,
          title: podcast.title,
          progress: position.inSeconds,
          imageUrl: podcast.imageUrl,
          audioUrl: podcast.mediaUrl,
          uuid: podcast.uuid,
        ),
      ),
    );
  }

  void _showExpandedPlayer() {
    if (currentPodcast == null) return;
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ExpandedPlayer(
        podcast: currentPodcast!,
        togglePlayback: _toggleMiniPlayerPlayback,
        podcastEpisodes: currentPodcastEpisodes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final playerHeight = screenHeight * 0.2;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: MultiBlocListener(
        listeners: [
          BlocListener<HomeBloc, HomeState>(
            listener: (context, state) async {
              // Deep Link Handling Result
              if (state.deepState == RequestState.loaded) {
                if (state.deepEpisode != null) {
                  if (state.deepEpisode!.uuid != _lastHandledEpisodeId) {
                    _lastHandledEpisodeId = state.deepEpisode!.uuid;
                    debugPrint(
                      "MainScreenListener: Deep Episode loaded: ${state.deepEpisode!.title}",
                    );
                    _onSelectNewPodcast(state.deepEpisode!, Duration.zero, []);
                    Future.delayed(const Duration(milliseconds: 500), () {
                      if (mounted) _showExpandedPlayer();
                    });
                  }
                } else if (widget.episodeId != null &&
                    _lastHandledEpisodeId != widget.episodeId) {
                  // Only show error if we were actually expecting a deep link
                  _lastHandledEpisodeId = widget.episodeId;
                  Toasts.displayToast(
                    "Episode not found",
                    backGround: Colors.red,
                  );
                }
              }

              if (state.deepState == RequestState.error) {
                Toasts.displayToast(
                  state.error ?? "Error loading episode",
                  backGround: Colors.red,
                );
              }

              if (widget.episodeId != null) return;

              if (state.lastListenState == RequestState.loaded &&
                  state.lastListenEntity != null &&
                  currentPodcast == null) {
                final last = state.lastListenEntity!;

                final localProgress = await _progressStore.getProgress(
                  last.episodeModel.uuid,
                );
                final finalPosition =
                    (localProgress != null &&
                        localProgress.inSeconds > last.position.inSeconds)
                    ? localProgress
                    : last.position;

                setState(() {
                  currentPodcast = last.episodeModel;
                  showMiniPlayer = true;
                });

                if (!context.mounted) return;
                context.read<ProfileBloc>().add(
                  GetPodcastEpisodeByUuid(last.episodeModel.uuid),
                );

                await _progressStore.saveProgress(
                  last.episodeModel.uuid,
                  finalPosition,
                );
                _initializeLastListenInHandler(
                  last.episodeModel,
                  finalPosition,
                );
              }
            },
          ),
          BlocListener<ProfileBloc, ProfileState>(
            listener: (context, state) {
              if (state.episodes != null && state.episodes!.isNotEmpty) {
                if (currentPodcast != null &&
                    state.episodes!.any(
                      (e) => e.uuid == currentPodcast!.uuid,
                    )) {
                  setState(() {
                    currentPodcastEpisodes = state.episodes!;
                  });
                }
              }
            },
          ),
        ],
        child: BlocBuilder<HomeBloc, HomeState>(
          builder: (context, state) {
            return Stack(
              children: [
                IndexedStack(index: currentIndex, children: _pages),
                if (state.deepState == RequestState.loading && widget.episodeId != null)
                  Container(
                    color: Colors.black.withOpacity(0.3),
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
                if (showMiniPlayer && currentPodcast != null)
                  GestureDetector(
                    onTap: _showExpandedPlayer,
                    child: MiniPlayer(
                      podcast: currentPodcast!,
                      togglePlayback: _toggleMiniPlayerPlayback,
                      bottomPadding: bottomPadding,
                      height: playerHeight,
                      onHide: () => setState(() => showMiniPlayer = false),
                      episodes: currentPodcastEpisodes,
                    ),
                  ),
                _buildBottomNavigation(bottomPadding),
              ],
            );
          },
        ),
      ),
      floatingActionButton: showMiniPlayer
          ? null
          : _buildFloatingPlayButton(context),
    );
  }

  void _initializeLastListenInHandler(EpisodeModel podcast, Duration position) {
    try {
      final mediaItem = MediaItem(
        id: podcast.mediaUrl,
        album: "Listen",
        title: podcast.title,
        artUri: podcast.imageUrl.isNotEmpty
            ? Uri.tryParse(podcast.imageUrl)
            : null,
        displayDescription: podcast.description,
        extras: {
          'uuid': podcast.uuid,
          'progress': position.inSeconds,
          'contentType': podcast.contentType.name,
          'userId': podcast.userId,
        },
      );
      audioHandler.updateMediaItem(mediaItem);
    } catch (e) {
      debugPrint("Error initializing last listen: $e");
    }
  }

  Widget _buildFloatingPlayButton(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        final isLoadingPodcast = state.lastListenState == RequestState.loading;

        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).size.height * 0.1,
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
                    if (currentPodcast != null) {
                      setState(() => showMiniPlayer = true);
                      if (audioHandler.mediaItem.value?.extras?['uuid'] !=
                          currentPodcast!.uuid) {
                        final savedProgress = await _progressStore.getProgress(
                          currentPodcast!.uuid,
                        );
                        _loadAndPlayAudio(
                          currentPodcast!,
                          progress: savedProgress?.inSeconds ?? 0,
                        );
                      }
                      return;
                    }

                    final lastEpisode = state.lastListenEntity?.episodeModel;
                    final remoteProgress = state.lastListenEntity?.position;

                    if (lastEpisode != null &&
                        lastEpisode.mediaUrl.isNotEmpty) {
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

                      _loadAndPlayAudio(
                        lastEpisode,
                        progress: finalProgressSeconds,
                      );
                    } else {
                      Toasts.displayToast(
                        AppTexts.pleaseSelect,
                        backGround: AppColors.primary,
                      );
                    }
                  },
          ),
        );
      },
    );
  }

  Widget _buildBottomNavigation(double bottomPadding) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        height: 80 + bottomPadding,
        child: Stack(
          children: [
            CustomPaint(
              size: const Size(double.infinity, 80),
              painter: SmallBNBPainter(),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(Icons.home_outlined, Icons.home, 0),
                    _buildNavItem(Icons.group_outlined, Icons.group, 1),
                    _buildNavItem(Icons.menu_book_outlined, Icons.menu_book, 2),
                    _buildNavItem(Icons.favorite_border, Icons.favorite, 3),
                    _buildNavItem(Icons.person_outline, Icons.person, 4),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, IconData activeIcon, int index) {
    final isSelected = currentIndex == index;
    return GestureDetector(
      onTap: () => changeTap(index),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 300),
        scale: isSelected ? 1.2 : 1.0,
        child: Icon(
          isSelected ? activeIcon : icon,
          color: Colors.white,
          size: isSelected ? 30 : 26,
        ),
      ),
    );
  }

  String stripHtmlTags(String htmlText) {
    final RegExp exp = RegExp(r"<[^>]*>", multiLine: true, caseSensitive: true);
    return htmlText.replaceAll(exp, '');
  }
}
