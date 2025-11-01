import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:just_audio/just_audio.dart';
import 'package:liste/core/global/audio_player.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_state.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/pages/published_tab.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/screens/fav_screen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/profile_page.dart';
import 'package:lottie/lottie.dart';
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
  double _dragOffset = 0;

  String? currentSource;

  @override
  void initState() {
    super.initState();

    GlobalAudioPlayer.instance.player.playerStateStream.listen((state) async {
      if (state.processingState == ProcessingState.completed) {
        final duration = await GlobalAudioPlayer.instance.getDuration();
        final totalSeconds = duration?.inSeconds ?? 0;

        await GlobalAudioPlayer.instance.stop();

        final completedProgress = totalSeconds;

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

        setState(() {
          isPlaying = false;
        });
      }
    });

    _pages = [
      BlocProvider(
        create: (_) => HomeBloc(
          getLastListenUseCase: sl(),
          saveLastListenUseCase: sl(),
          getUserProfileUseCase: sl(),
          getPodcastPopularByCat: sl(),
          getPodcastSearch: sl(),
        ),
        child: PodcastHomePage(
          categories: widget.categories,
          onSelectNew: (episode, progress) {
            currentSource = "Home";
            _onSelectNewPodcast(episode, progress);
            context.read<HomeBloc>().add(
              GetLastListenEvent(uid: FirebaseAuth.instance.currentUser!.uid),
            );
          },
        ),
      ),
      MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) =>
                PublishBloc(sl(), sl())..add(GetAllPublishedEvent()),
          ),
        ],
        child: PublishedTab(
          onSelectNew: (episode, progress) {
            currentSource = "Published";
            _onSelectNewPodcast(episode, progress);
            context.read<HomeBloc>().add(
              GetLastListenEvent(uid: FirebaseAuth.instance.currentUser!.uid),
            );
          },
          onComplete: (EpisodeModel episode, int progress) {},
        ),
      ),
      FavScreen(
        onSelectNew: (episode, progress) {
          currentSource = "Favs";
          _onSelectNewPodcast(episode, progress);
          context.read<HomeBloc>().add(
            GetLastListenEvent(uid: FirebaseAuth.instance.currentUser!.uid),
          );
        },
      ),
      BlocProvider(
        create: (context) =>
            ProfileBloc(sl(), sl(), sl(), sl(), sl(), sl(), sl(), sl())
              ..add(
                GetUserProfileEvent(
                  uid: FirebaseAuth.instance.currentUser!.uid,
                ),
              )
              ..add(GetUserCompletedEvent()),
        child: ListenerProfilePage(
          onSelectNew: (episode, progress) {
            currentSource = "Profile";
            _onSelectNewPodcast(episode, progress);
            context.read<HomeBloc>().add(
              GetLastListenEvent(uid: FirebaseAuth.instance.currentUser!.uid),
            );
          },
        ),
      ),
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeBloc>().add(
        GetLastListenEvent(uid: FirebaseAuth.instance.currentUser!.uid),
      );
    });
  }

  @override
  void dispose() {
    _progressSaveTimer?.cancel();
    GlobalAudioPlayer.instance.stop();
    super.dispose();
  }

  void changeTap(int index) => setState(() => currentIndex = index);

  void _onSelectNewPodcast(EpisodeModel podcast, int progress) {
    final oldPodcast = currentPodcast;

    setState(() {
      currentPodcast = podcast;
      currentPodcastId = podcast.uuid;
      showMiniPlayer = true;
      isPlaying = false;
      currentPodcastDuration = null;
      _dragOffset = 0;
    });

    _handleAudioTransition(oldPodcast, podcast, progress);
  }

  Future<void> _handleAudioTransition(
    EpisodeModel? oldPodcast,
    EpisodeModel newPodcast,
    int progress,
  ) async {
    final cache = PodcastCacheManager();
    Duration? oldPosition;

    if (oldPodcast != null) {
      oldPosition = await GlobalAudioPlayer.instance.getPosition();
    }

    _progressSaveTimer?.cancel();
    await GlobalAudioPlayer.instance.stop();

    if (oldPodcast != null && oldPosition != null) {
      await cache.saveProgress(oldPodcast.uuid, oldPosition);

      context.read<HomeBloc>().add(
        SaveLastListenEvent(
          uid: FirebaseAuth.instance.currentUser!.uid,
          progress: oldPosition,
          episodeModel: oldPodcast,
        ),
      );

      context.read<ProfileBloc>().add(
        SaveUserProgressEvent(
          UserProgressModel(
            uid: FirebaseAuth.instance.currentUser!.uid,
            title: oldPodcast.title,
            progress: oldPosition.inSeconds,
            imageUrl: oldPodcast.imageUrl,
            audioUrl: oldPodcast.audioUrl,
            uuid: oldPodcast.uuid,
          ),
        ),
      );
    }

    unawaited(_loadAndPlayAudio(newPodcast, cache, progress: progress));

    context.read<ProfileBloc>().add(
      SaveUserProgressEvent(
        UserProgressModel(
          uid: FirebaseAuth.instance.currentUser!.uid,
          title: newPodcast.title,
          progress: progress,
          imageUrl: newPodcast.imageUrl,
          audioUrl: newPodcast.audioUrl,
          uuid: newPodcast.uuid,
        ),
      ),
    );
  }

  Future<void> _loadAndPlayAudio(
    EpisodeModel podcast,
    PodcastCacheManager cache, {
    int progress = 0,
  }) async {
    try {
      await GlobalAudioPlayer.instance.setUrl(podcast.audioUrl);

      final savedProgress = Duration(seconds: progress);
      if (savedProgress > Duration.zero) {
        await GlobalAudioPlayer.instance.seek(savedProgress);
      }

      final duration = await GlobalAudioPlayer.instance.getDuration();
      GlobalAudioPlayer.instance.play();

      if (mounted) {
        setState(() {
          isPlaying = true;
          currentPodcastDuration = duration;
        });
      }

      _startProgressSaving(podcast.uuid, cache);
    } catch (e) {
      if (mounted) {
        Toasts.displayToast("Error loading podcast", backGround: Colors.red);
        setState(() => showMiniPlayer = false);
      }
    }
  }

  void _toggleMiniPlayerPlayback() async {
    if (currentPodcast == null) return;
    final cache = PodcastCacheManager();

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
      _startProgressSaving(currentPodcast!.uuid, cache);
    }

    setState(() => isPlaying = !isPlaying);
  }

  void _startProgressSaving(String episodeId, PodcastCacheManager cache) {
    _progressSaveTimer?.cancel();
    _progressSaveTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      final position = await GlobalAudioPlayer.instance.getPosition();
      final duration = currentPodcastDuration;
      if (currentPodcast == null || duration == null) return;

      if (position >= duration) {
        _progressSaveTimer?.cancel();
        if (mounted && isPlaying) {
          setState(() => isPlaying = false);
        }
        return;
      }

      await cache.saveProgress(episodeId, position);

      context.read<HomeBloc>().add(
        SaveLastListenEvent(
          uid: FirebaseAuth.instance.currentUser!.uid,
          progress: position,
          episodeModel: currentPodcast!,
        ),
      );

      context.read<ProfileBloc>().add(
        SaveUserProgressEvent(
          UserProgressModel(
            uid: FirebaseAuth.instance.currentUser!.uid,
            title: currentPodcast!.title,
            progress: position.inSeconds,
            imageUrl: currentPodcast!.imageUrl,
            audioUrl: currentPodcast!.audioUrl,
            uuid: currentPodcast!.uuid,
          ),
        ),
      );
    });
  }

  String formatProgress(Duration position, Duration total) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final posMinutes = twoDigits(position.inMinutes.remainder(60));
    final posSeconds = twoDigits(position.inSeconds.remainder(60));
    final totalMinutes = twoDigits(total.inMinutes.remainder(60));
    final totalSeconds = twoDigits(total.inSeconds.remainder(60));
    return "$posMinutes:$posSeconds / $totalMinutes:$totalSeconds";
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
            _buildMiniPlayer(bottomPadding, playerHeight),
          _buildBottomNavigation(bottomPadding),
        ],
      ),
      floatingActionButton: showMiniPlayer
          ? null
          : _buildFloatingPlayButton(context),
    );
  }

  Widget _buildMiniPlayer(double bottomPadding, double playerHeight) {
    return GestureDetector(
      onVerticalDragUpdate: (details) {
        setState(() {
          _dragOffset += details.delta.dy;
          if (_dragOffset < 0) _dragOffset = 0;
        });
      },
      onVerticalDragEnd: (details) {
        if (_dragOffset > playerHeight / 2 ||
            (details.primaryVelocity != null &&
                details.primaryVelocity! > 500)) {
          setState(() => showMiniPlayer = false);
          _dragOffset = 0;
        } else {
          setState(() => _dragOffset = 0);
        }
      },
      child: Align(
        alignment: Alignment.bottomCenter,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _dragOffset, 0),
          margin: EdgeInsets.only(
            bottom: bottomPadding + 90,
            right: 15,
            left: 15,
          ),
          padding: const EdgeInsets.all(12),
          width: double.infinity,
          height: playerHeight,
          decoration: BoxDecoration(
            color: AppColors.primary2,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CachedNetworkImage(
                      imageUrl: currentPodcast!.imageUrl,
                      width: 55,
                      height: 55,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) =>
                          const Icon(Icons.error_outline, color: Colors.white),
                      placeholder: (_, __) => Lottie.asset(AppImages.loading),
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.replay_5, color: Colors.white),
                        onPressed: () async {
                          final pos = await GlobalAudioPlayer.instance
                              .getPosition();
                          final newPos = pos - const Duration(seconds: 5);

                          await GlobalAudioPlayer.instance.seek(
                            newPos < Duration.zero ? Duration.zero : newPos,
                          );
                        },
                      ),
                      IconButton(
                        icon: isPlaying
                            ? const Icon(
                                Icons.pause_circle,
                                color: Colors.white,
                                size: 35,
                              )
                            : const Icon(
                                Icons.play_circle,
                                color: Colors.white,
                                size: 35,
                              ),
                        onPressed: _toggleMiniPlayerPlayback,
                      ),
                      IconButton(
                        icon: const Icon(Icons.forward_5, color: Colors.white),
                        onPressed: () async {
                          final pos = await GlobalAudioPlayer.instance
                              .getPosition();
                          final duration =
                              currentPodcastDuration ?? Duration.zero;
                          await GlobalAudioPlayer.instance.seek(
                            pos + const Duration(seconds: 5) > duration
                                ? duration
                                : pos + const Duration(seconds: 5),
                          );
                        },
                      ),
                      StreamBuilder<Duration>(
                        stream: GlobalAudioPlayer.instance.positionStream,
                        builder: (_, posSnapshot) {
                          final pos = posSnapshot.data ?? Duration.zero;
                          final total = currentPodcastDuration ?? Duration.zero;
                          return Text(
                            formatProgress(pos, total),
                            style: AppTextStyles.font14White,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
              Expanded(
                child: Html(
                  data: currentPodcast!.description,
                  style: {
                    "body": Style(
                      color: Colors.white,
                      fontSize: FontSize(14),
                      maxLines: 2,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  },
                ),
              ),
            ],
          ),
        ),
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
                    _buildNavItem(
                      Icons.music_note_outlined,
                      Icons.music_note,
                      1,
                    ),
                    _buildNavItem(Icons.favorite_border, Icons.favorite, 2),
                    _buildNavItem(Icons.person_outline, Icons.person, 3),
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
          final lastEpisode = context
              .read<HomeBloc>()
              .state
              .lastListenEntity
              ?.episodeModel;

          if (lastEpisode != null && lastEpisode.audioUrl.isNotEmpty) {
            if (currentPodcastId == lastEpisode.uuid) {
              setState(() => showMiniPlayer = true);
              return;
            }

            final cache = PodcastCacheManager();

            setState(() {
              showMiniPlayer = true;
              currentPodcast = lastEpisode;
              currentPodcastId = lastEpisode.uuid;
              isPlaying = false;
              currentPodcastDuration = null;
            });

            unawaited(_loadAndPlayAudio(lastEpisode, cache));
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
    bool isSelected = currentIndex == index;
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
