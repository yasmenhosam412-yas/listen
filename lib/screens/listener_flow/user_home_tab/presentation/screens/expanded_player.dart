import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
import 'package:lottie/lottie.dart';

import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../../core/widgets/download_button.dart';
import '../../../../../main.dart';

class ExpandedPlayer extends StatefulWidget {
  final EpisodeModel podcast;
  final List<EpisodeModel> podcastEpidsodes;
  final VoidCallback togglePlayback;

  const ExpandedPlayer({
    super.key,
    required this.podcast,
    required this.togglePlayback,
    required this.podcastEpidsodes,
  });

  @override
  State<ExpandedPlayer> createState() => _ExpandedPlayerState();
}

class _ExpandedPlayerState extends State<ExpandedPlayer> {
  double _sliderValue = 0;
  bool _dragging = false;
  Timer? _lastListenTimer;

  @override
  void initState() {
    super.initState();
    _startLastListenTimer();
  }

  @override
  void dispose() {
    _lastListenTimer?.cancel();
    super.dispose();
  }

  void _startLastListenTimer() {
    _lastListenTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _saveLastListen();
    });
  }

  void _saveLastListen() {
    final mediaItem = audioHandler.mediaItem.value;
    if (mediaItem != null) {
      final position = audioHandler.player.position;
      if (position == Duration.zero) return;

      final currentUuid = mediaItem.extras?['uuid'];

      final currentEpisode = widget.podcastEpidsodes.firstWhere(
        (e) => e.uuid == currentUuid,
        orElse: () => widget.podcast,
      );

      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        context.read<HomeBloc>().add(
          SaveLastListenEvent(
            episodeModel: currentEpisode,
            uid: uid,
            progress: position,
          ),
        );

        context.read<ProfileBloc>().add(
          SaveUserProgressEvent(
            UserProgressModel(
              uid: uid,
              title: currentEpisode.title,
              progress: position.inSeconds,
              imageUrl: currentEpisode.imageUrl,
              audioUrl: currentEpisode.audioUrl,
              uuid: currentEpisode.uuid,
            ),
          ),
        );
      }
    }
  }

  void _updateQueue(List<EpisodeModel> episodes) {
    final queue = episodes
        .map(
          (e) => MediaItem(
            id: e.audioUrl,
            title: e.title,
            artUri: Uri.parse(e.imageUrl),
            displayDescription: e.description,
            extras: {'uuid': e.uuid},
          ),
        )
        .toList();
    audioHandler.updateQueue(queue);
  }

  Widget _actionButton(IconData icon, VoidCallback onTap, {Color? color}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        onPressed: onTap,
        icon: Icon(icon, color: AppColors.primary2, size: 24),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, profileState) {
        return BlocBuilder<FavBloc, FavState>(
          builder: (context, favState) {
            return StreamBuilder<MediaItem?>(
              stream: audioHandler.mediaItem,
              builder: (context, mediaSnapshot) {
                final currentItem = mediaSnapshot.data;
                final currentUuid =
                    currentItem?.extras?['uuid'] ?? widget.podcast.uuid;
                final isFav = favState.favListUUIDS.contains(currentUuid);
                List<EpisodeModel> episodes = widget.podcastEpidsodes;
                if (episodes.isEmpty &&
                    profileState.episodes != null &&
                    profileState.episodes!.isNotEmpty) {
                  if (profileState.episodes!.any(
                    (e) => e.uuid == currentUuid,
                  )) {
                    episodes = profileState.episodes!;
                  }
                }
                if (episodes.isEmpty) {
                  episodes = [widget.podcast];
                }

                _updateQueue(episodes);

                return DraggableScrollableSheet(
                  initialChildSize: 0.95,
                  minChildSize: 0.6,
                  maxChildSize: 0.95,
                  builder: (_, controller) {
                    return Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        color: AppColors.primary2,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(30),
                        ),
                      ),
                      child: SingleChildScrollView(
                        controller: controller,
                        child: Column(
                          children: [
                            Container(
                              width: 45,
                              height: 5,
                              margin: const EdgeInsets.only(bottom: 25),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),

                            Center(
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(25),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.3,
                                      ),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(25),
                                  child: CachedNetworkImage(
                                    imageUrl:
                                        currentItem?.artUri?.toString() ??
                                        widget.podcast.imageUrl,
                                    width: 280,
                                    height: 280,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) =>
                                        Lottie.asset(AppImages.loading),
                                    errorWidget: (context, url, error) =>
                                        Image.asset(AppImages.noImage),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 30),
                            Text(
                              currentItem?.title ?? widget.podcast.title,
                              style: AppTextStyles.font16White.copyWith(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),

                            const SizedBox(height: 10),

                            SizedBox(
                              height: 60,
                              child: SingleChildScrollView(
                                child: Html(
                                  data:
                                      currentItem?.displayDescription ??
                                      widget.podcast.description,
                                  style: {
                                    "body": Style(
                                      color: Colors.white70,
                                      fontSize: FontSize(14),
                                      textAlign: TextAlign.center,
                                      margin: Margins.zero,
                                      padding: HtmlPaddings.zero,
                                    ),
                                  },
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            StreamBuilder<Duration>(
                              stream: audioHandler.player.positionStream,
                              builder: (context, snapshot) {
                                final position =
                                    snapshot.data ??
                                    audioHandler.player.position;
                                final total =
                                    currentItem?.duration ?? Duration.zero;

                                if (!_dragging && total.inMilliseconds > 0) {
                                  _sliderValue =
                                      (position.inMilliseconds /
                                              total.inMilliseconds)
                                          .clamp(0.0, 1.0);
                                }

                                return Column(
                                  children: [
                                    SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        trackHeight: 4,
                                        thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 10,
                                        ),
                                        overlayShape:
                                            const RoundSliderOverlayShape(
                                              overlayRadius: 20,
                                            ),
                                        activeTrackColor: Colors.white,
                                        inactiveTrackColor: Colors.white24,
                                        thumbColor: Colors.white,
                                      ),
                                      child: Slider(
                                        min: 0,
                                        max: 1,
                                        value: _sliderValue.clamp(0, 1),
                                        onChangeStart: (_) => _dragging = true,
                                        onChanged: (value) => setState(() {
                                          _sliderValue = value;
                                        }),
                                        onChangeEnd: (value) async {
                                          _dragging = false;
                                          final newPos = Duration(
                                            milliseconds:
                                                (value * total.inMilliseconds)
                                                    .toInt(),
                                          );
                                          await audioHandler.seek(newPos);
                                          _saveLastListen();
                                        },
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            _formatDuration(position),
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12,
                                            ),
                                          ),
                                          Text(
                                            _formatDuration(total),
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),

                            const SizedBox(height: 10),

                            StreamBuilder<PlaybackState>(
                              stream: audioHandler.playbackState,
                              builder: (context, snapshot) {
                                final playing = snapshot.data?.playing ?? false;
                                return Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.skip_previous,
                                        color: Colors.white,
                                        size: 40,
                                      ),
                                      onPressed: () {
                                        audioHandler.skipToPrevious();
                                        _saveLastListen();
                                      },
                                    ),
                                    const SizedBox(width: 10),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.replay_10,
                                        color: Colors.white,
                                        size: 30,
                                      ),
                                      onPressed: () async {
                                        final pos =
                                            audioHandler.player.position;
                                        await audioHandler.seek(
                                          pos - const Duration(seconds: 10),
                                        );
                                        setState(() {});
                                        _saveLastListen();
                                      },
                                    ),
                                    const SizedBox(width: 15),
                                    IconButton(
                                      icon: Icon(
                                        playing
                                            ? Icons.pause_circle_filled
                                            : Icons.play_circle_filled,
                                        size: 55,
                                        color: Colors.white,
                                      ),
                                      onPressed: widget.togglePlayback,
                                    ),
                                    const SizedBox(width: 15),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.forward_10,
                                        color: Colors.white,
                                        size: 30,
                                      ),
                                      onPressed: () async {
                                        final pos =
                                            audioHandler.player.position;
                                        await audioHandler.seek(
                                          pos + const Duration(seconds: 10),
                                        );
                                        setState(() {});
                                        _saveLastListen();
                                      },
                                    ),
                                    const SizedBox(width: 10),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.skip_next,
                                        color: Colors.white,
                                        size: 40,
                                      ),
                                      onPressed: () {
                                        audioHandler.skipToNext();
                                        _saveLastListen();
                                      },
                                    ),
                                  ],
                                );
                              },
                            ),

                            const SizedBox(height: 20),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _actionButton(Icons.share, () {
                                  final currentUuid =
                                      currentItem?.extras?['uuid'] ??
                                      widget.podcast.uuid ??
                                      '';

                                  if (currentUuid.isNotEmpty) {
                                    final link =
                                        "https://liste-2556d.web.app/redirect.html?uuid=$currentUuid";

                                    Share.share(
                                      "🎧 Listen to this episode on Liste\n$link",
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Unable to share: episode not found',
                                        ),
                                      ),
                                    );
                                  }
                                }),
                                DownloadButton(
                                  fileUrl:
                                      currentItem?.id ??
                                      widget.podcast.audioUrl,
                                  fileName:
                                      '${currentItem?.title ?? widget.podcast.title}.mp3',
                                ),
                                _actionButton(
                                  isFav
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  () {
                                    final currentEpisode = episodes.firstWhere(
                                      (e) => e.uuid == currentUuid,
                                      orElse: () => widget.podcast,
                                    );
                                    context.read<FavBloc>().add(
                                      ToggleFavEvent(
                                        episode: currentEpisode,
                                        podcastSerisec: episodes,
                                      ),
                                    );
                                  },
                                  color: isFav
                                      ? Colors.red
                                      : AppColors.primary2,
                                ),
                                _actionButton(Icons.timer_outlined, () {}),
                              ],
                            ),

                            const SizedBox(height: 30),
                            const Divider(color: Colors.white12, thickness: 1),
                            const SizedBox(height: 20),

                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                "${AppTexts.allEpisodes} (${episodes.length})",
                                style: AppTextStyles.font16White.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            const SizedBox(height: 15),

                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: episodes.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final episode = episodes[index];
                                final isPlaying = episode.uuid == currentUuid;

                                return GestureDetector(
                                  onTap: () async {
                                    final progress =
                                        await PodcastProgressStore()
                                            .getProgress(episode.uuid);
                                    audioHandler.updateMediaItem(
                                      MediaItem(
                                        id: episode.audioUrl,
                                        title: episode.title,
                                        artUri: Uri.parse(episode.imageUrl),
                                        displayDescription: episode.description,
                                        extras: {
                                          'uuid': episode.uuid,
                                          'progress': progress?.inSeconds ?? 0,
                                        },
                                      ),
                                    );
                                    audioHandler.play();
                                    _saveLastListen();
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: isPlaying
                                          ? Colors.white.withValues(alpha: 0.15)
                                          : Colors.white.withValues(
                                              alpha: 0.05,
                                            ),
                                      borderRadius: BorderRadius.circular(15),
                                      border: isPlaying
                                          ? Border.all(color: Colors.white30)
                                          : null,
                                    ),
                                    child: Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          child: CachedNetworkImage(
                                            imageUrl: episode.imageUrl,
                                            width: 55,
                                            height: 55,
                                            fit: BoxFit.cover,
                                            placeholder: (context, url) =>
                                                Lottie.asset(AppImages.loading),
                                            errorWidget:
                                                (context, url, error) =>
                                                    Image.asset(
                                                      AppImages.noImage,
                                                    ),
                                          ),
                                        ),
                                        const SizedBox(width: 15),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                episode.title.replaceAll(
                                                  RegExp(r'<[^>]*>|&[^;]+;'),
                                                  ' ',
                                                ),
                                                style: AppTextStyles.font14White
                                                    .copyWith(
                                                      fontWeight: isPlaying
                                                          ? FontWeight.bold
                                                          : FontWeight.normal,
                                                    ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                episode.description.replaceAll(
                                                  RegExp(r'<[^>]*>|&[^;]+;'),
                                                  ' ',
                                                ),
                                                style: AppTextStyles.font14White
                                                    .copyWith(
                                                      color: Colors.white60,
                                                    ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (isPlaying)
                                          const Icon(
                                            Icons.graphic_eq,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
  }
}
