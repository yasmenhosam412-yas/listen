import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/screens/fav_screen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/profile_page.dart';
import '../../core/widgets/mini_player.dart';
import '../../core/widgets/nav_shape.dart';
import '../../main.dart';

class MainScreenListener extends StatefulWidget {
  final List<String> categories;

  const MainScreenListener({super.key, required this.categories});

  @override
  State<MainScreenListener> createState() => _MainScreenListenerState();
}

class _MainScreenListenerState extends State<MainScreenListener>
    with SingleTickerProviderStateMixin {
  late final List<Widget> _pages;
  int currentIndex = 0;

  bool showMiniPlayer = false;
  EpisodeModel? currentPodcast;
  Timer? _progressSaveTimer;
  StreamSubscription<PlaybackState>? _playbackStateSub;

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
    });
  }

  @override
  void dispose() {
    _progressSaveTimer?.cancel();
    _playbackStateSub?.cancel();
    audioHandler.stop();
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
        await _progressStore.saveProgress(currentPodcast!.uuid, Duration.zero);

        if (!mounted) return;

        context.read<ProfileBloc>().add(
          SaveUserCompletedEvent(
            UserProgressModel(
              uid: FirebaseAuth.instance.currentUser!.uid,
              uuid: currentPodcast!.uuid,
              audioUrl: currentPodcast!.audioUrl,
              imageUrl: currentPodcast!.imageUrl,
              progress: totalSeconds,
              title: currentPodcast!.title,
            ),
          ),
        );

        if (currentPodcast?.source == "Published") {
          context.read<PublishBloc>().add(
            StaticsEvent(
              userId: currentPodcast?.userId ?? "",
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
        onSelectNew: (episode, progress) =>
            _onSelectNewPodcast(episode, progress),
        favedCats: widget.categories,
      ),
      FavScreen(
        onSelectNew: (episode, progress) =>
            _onSelectNewPodcast(episode, progress),
      ),
      ListenerProfilePage(
        onSelectNew: (episode, progress) =>
            _onSelectNewPodcast(episode, progress),
      ),
    ];
  }

  void _onSelectNewPodcast(EpisodeModel podcast, Duration progress) {
    setState(() {
      currentPodcast = podcast;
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
    final startProgress = savedProgress?.inSeconds ?? progress;

    await _loadAndPlayAudio(newPodcast, progress: startProgress);

    _saveProgress(newPodcast, Duration(seconds: startProgress));
  }

  Future<void> _loadAndPlayAudio(
    EpisodeModel podcast, {
    int progress = 0,
  }) async {
    try {
      final mediaItem = MediaItem(
        id: podcast.audioUrl,
        album: "Listen",
        title: stripHtmlTags(podcast.description),
        artUri: podcast.imageUrl.isNotEmpty
            ? Uri.tryParse(podcast.imageUrl)
            : null,
      );

      await audioHandler.updateMediaItem(mediaItem);
      if (progress > 0) {
        await audioHandler.seek(Duration(seconds: progress));
      }
      await audioHandler.play();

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
      await _progressStore.saveProgress(episodeId, position);
      _saveProgress(currentPodcast!, position);
    });
  }

  void _saveProgress(EpisodeModel podcast, Duration position) {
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
          audioUrl: podcast.audioUrl,
          uuid: podcast.uuid,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final playerHeight = screenHeight * 0.3;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          IndexedStack(index: currentIndex, children: _pages),
          if (showMiniPlayer && currentPodcast != null)
            MiniPlayer(
              podcast: currentPodcast!,
              togglePlayback: _toggleMiniPlayerPlayback,
              bottomPadding: bottomPadding,
              height: playerHeight,
              onHide: () => setState(() => showMiniPlayer = false),
            ),
          _buildBottomNavigation(bottomPadding),
        ],
      ),
      floatingActionButton: showMiniPlayer
          ? null
          : _buildFloatingPlayButton(context),
    );
  }

  Widget _buildFloatingPlayButton(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).size.height * 0.1,
      ),
      child: FloatingActionButton.extended(
        shape: const CircleBorder(
          side: BorderSide(color: Colors.black, width: 1.5),
        ),
        backgroundColor: AppColors.primary.withValues(alpha: 0.4),
        label: ClipOval(
          child: Image.asset(AppImages.headphones, width: 50, height: 50),
        ),
        onPressed: () async {
          if (currentPodcast != null) {
            setState(() => showMiniPlayer = true);
            return;
          }

          final lastEpisode = context
              .read<HomeBloc>()
              .state
              .lastListenEntity
              ?.episodeModel;

          if (lastEpisode != null && lastEpisode.audioUrl.isNotEmpty) {
            final savedProgress = await _progressStore.getProgress(
              lastEpisode.uuid,
            );

            if (!context.mounted) return;

            setState(() {
              showMiniPlayer = true;
              currentPodcast = lastEpisode;
            });

            _loadAndPlayAudio(
              lastEpisode,
              progress: savedProgress?.inSeconds ?? 0,
            );
          } else {
            Toasts.displayToast(
              "Please select a podcast first",
              backGround: AppColors.primary,
            );
          }
        },
      ),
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
                    _buildNavItem(Icons.favorite_border, Icons.favorite, 1),
                    _buildNavItem(Icons.person_outline, Icons.person, 2),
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
