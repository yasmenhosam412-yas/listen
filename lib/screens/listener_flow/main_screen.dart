import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import 'package:liste/core/global/audio_player.dart';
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
  bool isPlaying = false;
  String? currentPodcastId;
  EpisodeModel? currentPodcast;
  Duration? currentPodcastDuration;
  Timer? _progressSaveTimer;
  StreamSubscription<PlayerState>? _playerStateSub;

  String? currentSource;
  final PodcastProgressStore _progressStore = PodcastProgressStore();

  @override
  void initState() {
    super.initState();
    _initializePages();
    _listenToPlayerCompletion();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeBloc>().add(
        GetLastListenEvent(uid: FirebaseAuth.instance.currentUser!.uid),
      );
    });
  }

  @override
  void dispose() {
    _progressSaveTimer?.cancel();
    _playerStateSub?.cancel();
    GlobalAudioPlayer.instance.stop();
    super.dispose();
  }

  void changeTap(int index) => setState(() => currentIndex = index);

  void _listenToPlayerCompletion() {
    _playerStateSub = GlobalAudioPlayer.instance.player.playerStateStream
        .listen((state) async {
          if (state.processingState == ProcessingState.completed &&
              currentPodcast != null) {
            final duration = await GlobalAudioPlayer.instance.getDuration();
            final totalSeconds = duration?.inSeconds ?? 0;

            await GlobalAudioPlayer.instance.stop();

            final completedProgress = totalSeconds;

            await _progressStore.saveProgress(
              currentPodcast!.uuid,
              Duration.zero,
            );

            context.read<ProfileBloc>().add(
              SaveUserCompletedEvent(
                UserProgressModel(
                  uid: FirebaseAuth.instance.currentUser!.uid,
                  uuid: currentPodcast!.uuid,
                  audioUrl: currentPodcast!.audioUrl,
                  imageUrl: currentPodcast!.imageUrl,
                  progress: completedProgress,
                  title: currentPodcast!.title,
                ),
              ),
            );

            context.read<HomeBloc>().add(
              SaveLastListenEvent(
                uid: FirebaseAuth.instance.currentUser!.uid,
                progress: Duration(seconds: completedProgress),
                episodeModel: currentPodcast!,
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

            if (mounted) setState(() => isPlaying = false);
          }
        });
  }

  void _initializePages() {
    _pages = [
      PodcastHomePageAllCategories(
        onSelectNew: (episode, progress) {
          currentSource = "Home";
          _onSelectNewPodcast(episode, progress);
        },
      ),
      FavScreen(
        onSelectNew: (episode, progress) {
          currentSource = "Favs";
          _onSelectNewPodcast(episode, progress);
        },
      ),
      ListenerProfilePage(
        onSelectNew: (episode, progress) {
          currentSource = "Profile";
          _onSelectNewPodcast(episode, progress);
        },
      ),
    ];
  }

  void _onSelectNewPodcast(EpisodeModel podcast, Duration progress) {
    final oldPodcast = currentPodcast;

    setState(() {
      currentPodcast = podcast;
      currentPodcastId = podcast.uuid;
      showMiniPlayer = true;
      isPlaying = false;
      currentPodcastDuration = null;
    });

    _handleAudioTransition(oldPodcast, podcast, progress.inSeconds);
  }

  Future<void> _handleAudioTransition(
    EpisodeModel? oldPodcast,
    EpisodeModel newPodcast,
    int progress,
  ) async {
    Duration? oldPosition;

    if (oldPodcast != null) {
      oldPosition = await GlobalAudioPlayer.instance.getPosition();
    }

    _progressSaveTimer?.cancel();
    await GlobalAudioPlayer.instance.stop();

    if (oldPodcast != null && oldPosition != null) {
      await _progressStore.saveProgress(oldPodcast.uuid, oldPosition);
      _saveProgress(oldPodcast, oldPosition);
    }

    final savedProgress = await _progressStore.getProgress(newPodcast.uuid);
    final startProgress = savedProgress?.inSeconds ?? progress;

    await _loadAndPlayAudio(newPodcast, progress: startProgress);

    context.read<ProfileBloc>().add(
      SaveUserProgressEvent(
        UserProgressModel(
          uid: FirebaseAuth.instance.currentUser!.uid,
          title: newPodcast.title,
          progress: startProgress,
          imageUrl: newPodcast.imageUrl,
          audioUrl: newPodcast.audioUrl,
          uuid: newPodcast.uuid,
        ),
      ),
    );

    context.read<HomeBloc>().add(
      SaveLastListenEvent(
        uid: FirebaseAuth.instance.currentUser!.uid,
        progress: Duration(seconds: startProgress),
        episodeModel: newPodcast,
      ),
    );
  }

  Future<void> _loadAndPlayAudio(
    EpisodeModel podcast, {
    int progress = 0,
  }) async {
    try {
      await GlobalAudioPlayer.instance.setUrl(podcast.audioUrl);

      if (progress > 0) {
        await GlobalAudioPlayer.instance.seek(Duration(seconds: progress));
      }

      final duration = await GlobalAudioPlayer.instance.getDuration();
      GlobalAudioPlayer.instance.play();

      if (mounted) {
        setState(() {
          isPlaying = true;
          currentPodcastDuration = duration;
        });
      }

      _startProgressSaving(podcast.uuid);
    } catch (e) {
      if (mounted) {
        Toasts.displayToast(
          "Problem loading podcast, please try again",
          backGround: Colors.red,
        );
        setState(() => showMiniPlayer = false);
      }
    }
  }

  void _toggleMiniPlayerPlayback() async {
    if (currentPodcast == null) return;

    if (isPlaying) {
      GlobalAudioPlayer.instance.pause();
      _progressSaveTimer?.cancel();
    } else {
      final position = await GlobalAudioPlayer.instance.getPosition();
      final duration = currentPodcastDuration;
      if (duration != null && position >= duration) {
        await GlobalAudioPlayer.instance.seek(Duration.zero);
      }
      GlobalAudioPlayer.instance.play();
      _startProgressSaving(currentPodcast!.uuid);
    }

    if (mounted) setState(() => isPlaying = !isPlaying);
  }

  void _startProgressSaving(String episodeId) {
    _progressSaveTimer?.cancel();
    _progressSaveTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (currentPodcast == null || currentPodcastDuration == null) return;

      final position = await GlobalAudioPlayer.instance.getPosition();
      final duration = currentPodcastDuration!;

      if (position.inMilliseconds >= duration.inMilliseconds) {
        _progressSaveTimer?.cancel();
        if (mounted && isPlaying) setState(() => isPlaying = false);
        return;
      }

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

  String formatProgress(Duration position, Duration total) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return "${twoDigits(position.inMinutes.remainder(60))}:${twoDigits(position.inSeconds.remainder(60))} / "
        "${twoDigits(total.inMinutes.remainder(60))}:${twoDigits(total.inSeconds.remainder(60))}";
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final playerHeight = (currentPodcast?.description.isNotEmpty ?? false)
        ? screenHeight * 0.175
        : screenHeight * 0.1;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          IndexedStack(index: currentIndex, children: _pages),
          if (showMiniPlayer && currentPodcast != null)
            MiniPlayer(
              podcast: currentPodcast!,
              isPlaying: isPlaying,
              togglePlayback: _toggleMiniPlayerPlayback,
              bottomPadding: bottomPadding,
              height: playerHeight,
              podcastDuration: currentPodcastDuration,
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

  Widget _buildFloatingPlayButton(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).size.height * 0.1,
      ),
      child: FloatingActionButton.extended(
        shape: const CircleBorder(
          side: BorderSide(color: Colors.black, width: 1.5),
        ),
        backgroundColor: AppColors.primary.withOpacity(0.4),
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

            setState(() {
              showMiniPlayer = true;
              currentPodcast = lastEpisode;
              currentPodcastId = lastEpisode.uuid;
              isPlaying = false;
              currentPodcastDuration = null;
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

  Widget _buildNavItem(IconData icon, IconData activeIcon, int index) {
    final isSelected = currentIndex == index;
    return GestureDetector(
      onTap: () => changeTap(index),
      child: AnimatedScale(
        scale: isSelected ? 1.2 : 1.0,
        duration: const Duration(milliseconds: 300),
        child: Icon(
          isSelected ? activeIcon : icon,
          color: Colors.white,
          size: isSelected ? 30 : 26,
        ),
      ),
    );
  }
}
