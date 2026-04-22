import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_state.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../../core/widgets/download_button.dart';
import '../../../../../main.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_event.dart';

class ExpandedPlayer extends StatefulWidget {
  final EpisodeModel podcast;
  final List<EpisodeModel> podcastEpisodes;
  final VoidCallback togglePlayback;
  final String source;

  const ExpandedPlayer({
    super.key,
    required this.podcast,
    required this.togglePlayback,
    required this.podcastEpisodes,
    required this.source,
  });

  @override
  State<ExpandedPlayer> createState() => _ExpandedPlayerState();
}

class _ExpandedPlayerState extends State<ExpandedPlayer> {
  double _sliderValue = 0;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    final seriesUuid =
        widget.podcast.userId != null && widget.podcast.userId!.isNotEmpty
            ? widget.podcast.userId!
            : widget.podcast.uuid;
    if (seriesUuid.isNotEmpty) {
      context.read<HomeBloc>().add(
            GetPodcastEpisodesEvent(uuid: seriesUuid, page: 1),
          );
    }
  }

  void _onScroll(ScrollMetrics metrics, String seriesUuid) {
    if (metrics.pixels >= metrics.maxScrollExtent - 200) {
      final state = context.read<HomeBloc>().state;
      final reachedMax =
          state.podcastEpisodesHasReachedMax[seriesUuid] ?? false;
      final isLoading =
          state.podcastEpisodesRequestState == RequestState.loading;

      if (!reachedMax && !isLoading) {
        final currentPage = state.podcastEpisodesPage[seriesUuid] ?? 1;
        context.read<HomeBloc>().add(
              GetPodcastEpisodesEvent(uuid: seriesUuid, page: currentPage + 1),
            );
      }
    }
  }

  void _updateQueue(List<EpisodeModel> episodes) {
    if (episodes.isEmpty) return;

    final currentQueue = audioHandler.queue.value;
    final newQueue = episodes
        .map(
          (e) => MediaItem(
            id: e.mediaUrl,
            title: e.title.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' '),
            artUri: Uri.parse(e.imageUrl),
            displayDescription: e.description,
            extras: {
              'uuid': e.uuid,
              'userId': e.userId,
              'contentType': e.contentType.name,
            },
          ),
        )
        .toList();

    bool isDifferent = currentQueue.length != newQueue.length;
    if (!isDifferent) {
      for (int i = 0; i < currentQueue.length; i++) {
        if (currentQueue[i].id != newQueue[i].id) {
          isDifferent = true;
          break;
        }
      }
    }

    if (isDifferent) {
      audioHandler.updateQueue(newQueue);
    }
  }

  Widget _actionButton(
    IconData icon,
    VoidCallback onTap,
    String tooltip, {
    Color? color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: color ?? Colors.black87, size: 20),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tooltip,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileBloc, ProfileState>(
      buildWhen: (previous, current) => previous.episodes != current.episodes,
      builder: (context, profileState) {
        return BlocBuilder<HomeBloc, HomeState>(
          builder: (context, homeState) {
            return StreamBuilder<MediaItem?>(
              stream: audioHandler.mediaItem,
              builder: (context, mediaSnapshot) {
                final currentItem = mediaSnapshot.data;
                final currentUuid =
                    currentItem?.extras?['uuid'] ?? widget.podcast.uuid;
                final seriesUuid = widget.podcast.userId != null &&
                        widget.podcast.userId!.isNotEmpty
                    ? widget.podcast.userId!
                    : widget.podcast.uuid;

                final List<EpisodeModel> episodes = [];
                final Set<String> seenUuids = {};

                void addUniqueEpisodes(List<EpisodeModel> list) {
                  for (var e in list) {
                    if (seenUuids.add(e.uuid)) {
                      episodes.add(e);
                    }
                  }
                }

                if (widget.podcastEpisodes.isNotEmpty) {
                  addUniqueEpisodes(widget.podcastEpisodes);
                }

                final paginatedEpisodes = homeState.podcastEpisodes[seriesUuid];
                if (paginatedEpisodes != null) {
                  addUniqueEpisodes(paginatedEpisodes);
                }

                if (profileState.episodes != null &&
                    profileState.episodes!.isNotEmpty) {
                  addUniqueEpisodes(profileState.episodes!);
                }

                if (seenUuids.add(widget.podcast.uuid)) {
                  episodes.insert(0, widget.podcast);
                }

                // If nothing is playing, or if it's the series info playing, 
                // we should show the first real episode (index 1) data instead of series info
                final bool hasRealEpisodes = episodes.length > 1;
                final activeUuid = currentItem?.extras?['uuid'] ?? 
                    (hasRealEpisodes ? episodes[1].uuid : widget.podcast.uuid);
                
                // If currently playing item is index 0 (podcast series data), show index 1
                final displayEpisode = (activeUuid == widget.podcast.uuid && hasRealEpisodes) 
                    ? episodes[1] 
                    : episodes.firstWhere((e) => e.uuid == activeUuid, orElse: () => widget.podcast);

                final cleanedTitle = displayEpisode.title.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ');

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _updateQueue(episodes);
                });

                return DraggableScrollableSheet(
                  initialChildSize: 0.95,
                  minChildSize: 0.7,
                  maxChildSize: 0.95,
                  builder: (_, controller) {
                    return Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(44)),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            top: -100,
                            right: -100,
                            child: Container(
                              width: 300,
                              height: 300,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary2.withOpacity(0.05),
                              ),
                            ),
                          ),

                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: NotificationListener<ScrollNotification>(
                              onNotification: (notification) {
                                if (notification is ScrollUpdateNotification) {
                                  _onScroll(notification.metrics, seriesUuid);
                                }
                                return false;
                              },
                              child: ListView(
                                controller: controller,
                                padding: const EdgeInsets.fromLTRB(28, 20, 28, 40),
                                children: [
                                  Center(
                                    child: Container(
                                      width: 40,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade300,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 32),

                                  Center(
                                    child: Container(
                                      width: MediaQuery.sizeOf(context).width * 0.82,
                                      height: MediaQuery.sizeOf(context).width * 0.82,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(48),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.12),
                                            blurRadius: 40,
                                            offset: const Offset(0, 24),
                                          ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(48),
                                        child: CachedNetworkImage(
                                          imageUrl: displayEpisode.imageUrl,
                                          fit: BoxFit.cover,
                                          placeholder: (context, url) => Container(
                                            color: Colors.white,
                                            child: const Center(
                                              child: CircularProgressIndicator(
                                                  color: AppColors.primary2),
                                            ),
                                          ),
                                          errorWidget: (context, url, error) =>
                                              Image.asset(AppImages.noImage),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 40),

                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cleanedTitle,
                                        style: const TextStyle(
                                          fontSize: 28,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF111827),
                                          letterSpacing: -1.0,
                                          height: 1.2,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Text(
                                            widget.source.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primary2,
                                              letterSpacing: 1.5,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Container(
                                            width: 4,
                                            height: 4,
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.grey,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          const Text(
                                            "Podcast",
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 36),

                                  StreamBuilder<Duration>(
                                    stream: audioHandler.player.positionStream,
                                    builder: (context, snapshot) {
                                      final position =
                                          snapshot.data ?? audioHandler.player.position;
                                      final total =
                                          currentItem?.duration ?? Duration.zero;

                                      if (!_dragging && total.inMilliseconds > 0) {
                                        _sliderValue = (position.inMilliseconds /
                                                total.inMilliseconds)
                                            .clamp(0.0, 1.0);
                                      }

                                      return Column(
                                        children: [
                                          SliderTheme(
                                            data: SliderTheme.of(context).copyWith(
                                              trackHeight: 8,
                                              thumbShape: const RoundSliderThumbShape(
                                                  enabledThumbRadius: 10, elevation: 5),
                                              overlayShape: const RoundSliderOverlayShape(
                                                  overlayRadius: 24),
                                              activeTrackColor: AppColors.primary2,
                                              inactiveTrackColor: AppColors.primary2.withOpacity(0.1),
                                              thumbColor: Colors.white,
                                              trackShape: const RoundedRectSliderTrackShape(),
                                            ),
                                            child: Slider(
                                              min: 0,
                                              max: 1,
                                              value: _sliderValue.clamp(0, 1),
                                              onChangeStart: (_) => _dragging = true,
                                              onChanged: (value) =>
                                                  setState(() => _sliderValue = value),
                                              onChangeEnd: (value) async {
                                                _dragging = false;
                                                final newPos = Duration(
                                                  milliseconds:
                                                      (value * total.inMilliseconds).toInt(),
                                                );
                                                await audioHandler.seek(newPos);
                                              },
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 4),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(_formatDuration(position),
                                                    style: const TextStyle(
                                                        color: Colors.black45,
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.bold)),
                                                Text(_formatDuration(total),
                                                    style: const TextStyle(
                                                        color: Colors.black45,
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.bold)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 28),

                                  StreamBuilder<PlaybackState>(
                                    stream: audioHandler.playbackState,
                                    builder: (context, snapshot) {
                                      final playing = snapshot.data?.playing ?? false;
                                      return Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.skip_previous_rounded,
                                                color: Color(0xFF1F2937), size: 48),
                                            onPressed: () async {
                                              final currentIndex = episodes.indexWhere((e) => e.uuid == activeUuid);
                                              if (currentIndex > 1) {
                                                final prevEp = episodes[currentIndex - 1];
                                                final progress = await PodcastProgressStore().getProgress(prevEp.uuid);
                                                audioHandler.updateMediaItem(MediaItem(
                                                  id: prevEp.mediaUrl,
                                                  title: prevEp.title.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' '),
                                                  artUri: Uri.parse(prevEp.imageUrl),
                                                  displayDescription: prevEp.description,
                                                  extras: {
                                                    'uuid': prevEp.uuid,
                                                    'userId': prevEp.userId,
                                                    'progress': progress?.inSeconds ?? 0,
                                                    'contentType': prevEp.contentType.name,
                                                  },
                                                ));
                                                audioHandler.play();
                                              } else {
                                                audioHandler.seek(Duration.zero);
                                              }
                                            },
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.replay_5_rounded,
                                                color: Color(0xFF1F2937), size: 34),
                                            onPressed: () {
                                              final currentPos = audioHandler.player.position;
                                              final newPos = currentPos - const Duration(seconds: 5);
                                              audioHandler.seek(newPos < Duration.zero ? Duration.zero : newPos);
                                            },
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              if (currentItem == null || currentUuid == widget.podcast.uuid) {
                                                // Start playing from the first real episode if nothing is active or series info is active
                                                final target = hasRealEpisodes ? episodes[1] : widget.podcast;
                                                audioHandler.updateMediaItem(MediaItem(
                                                  id: target.mediaUrl,
                                                  title: target.title.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' '),
                                                  artUri: Uri.parse(target.imageUrl),
                                                  displayDescription: target.description,
                                                  extras: {
                                                    'uuid': target.uuid,
                                                    'userId': target.userId,
                                                    'progress': 0,
                                                    'contentType': target.contentType.name,
                                                  },
                                                ));
                                                audioHandler.play();
                                              } else {
                                                widget.togglePlayback();
                                              }
                                            },
                                            child: AnimatedContainer(
                                              duration: const Duration(milliseconds: 200),
                                              height: 88,
                                              width: 88,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF111827),
                                                shape: BoxShape.circle,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black.withOpacity(0.2),
                                                    blurRadius: 20,
                                                    offset: const Offset(0, 10),
                                                  ),
                                                ],
                                              ),
                                              child: Icon(
                                                playing
                                                    ? Icons.pause_rounded
                                                    : Icons.play_arrow_rounded,
                                                size: 52,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.forward_5_rounded,
                                                color: Color(0xFF1F2937), size: 34),
                                            onPressed: () {
                                              final currentPos = audioHandler.player.position;
                                              final totalDuration = audioHandler.player.duration ?? Duration.zero;
                                              final newPos = currentPos + const Duration(seconds: 5);
                                              audioHandler.seek(newPos > totalDuration ? totalDuration : newPos);
                                            },
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.skip_next_rounded,
                                                color: Color(0xFF1F2937), size: 48),
                                            onPressed: () async {
                                              final currentIndex = episodes.indexWhere((e) => e.uuid == activeUuid);
                                              if (currentIndex != -1 && currentIndex < episodes.length - 1) {
                                                final nextEp = episodes[currentIndex + 1];
                                                final progress = await PodcastProgressStore().getProgress(nextEp.uuid);
                                                audioHandler.updateMediaItem(MediaItem(
                                                  id: nextEp.mediaUrl,
                                                  title: nextEp.title.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' '),
                                                  artUri: Uri.parse(nextEp.imageUrl),
                                                  displayDescription: nextEp.description,
                                                  extras: {
                                                    'uuid': nextEp.uuid,
                                                    'userId': nextEp.userId,
                                                    'progress': progress?.inSeconds ?? 0,
                                                    'contentType': nextEp.contentType.name,
                                                  },
                                                ));
                                                audioHandler.play();
                                              } else {
                                                audioHandler.seek(Duration.zero);
                                              }
                                            },
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 48),

                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 24, horizontal: 16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(32),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.03),
                                          blurRadius: 20,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                      children: [
                                        _actionButton(Icons.favorite_border_rounded, () {
                                          context.read<FavBloc>().add(
                                                ToggleFavEvent(
                                                  episode: EpisodeModel(
                                                    uuid: displayEpisode.uuid,
                                                    title: displayEpisode.title,
                                                    description:
                                                        displayEpisode.description,
                                                    mediaUrl: displayEpisode.mediaUrl,
                                                    imageUrl: displayEpisode.imageUrl,
                                                    source: (displayEpisode.source !=
                                                                null &&
                                                            displayEpisode
                                                                .source!.isNotEmpty)
                                                        ? displayEpisode.source
                                                        : widget.source,
                                                    contentType:
                                                        displayEpisode.contentType,
                                                    userId: displayEpisode.userId,
                                                  ),
                                                  podcastSerisec: [],
                                                ),
                                              );
                                        }, "Like"),
                                        _actionButton(Icons.ios_share_rounded, () {
                                          if (displayEpisode.uuid.isNotEmpty) {
                                            final link =
                                                "https://liste-2556d.web.app/redirect.html?uuid=${displayEpisode.uuid}";
                                            Share.share(link);
                                          }
                                        }, "Share"),
                                        _actionButton(Icons.playlist_add_rounded, () {
                                          context.read<ProfileBloc>().add(
                                                SaveUserPlanEvent(
                                                  displayEpisode,
                                                  uid: FirebaseAuth
                                                      .instance.currentUser!.uid,
                                                ),
                                              );
                                        }, "Plan"),
                                        DownloadButton(
                                          fileUrl: displayEpisode.mediaUrl,
                                          fileName:
                                              '${cleanedTitle}.mp3',
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 48),

                                  const Text(
                                    "Playing Next",
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF111827),
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 20),

                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: episodes.length > 1 ? episodes.length - 1 : 0,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 14),
                                    itemBuilder: (context, index) {
                                      // index 0 in UI list corresponds to episodes[1] in the actual list
                                      final episode = episodes[index + 1];
                                      final isPlaying = episode.uuid == activeUuid;

                                      return GestureDetector(
                                        onTap: () async {
                                          if (isPlaying) return;
                                          final progress = await PodcastProgressStore()
                                              .getProgress(episode.uuid);
                                          audioHandler.updateMediaItem(
                                            MediaItem(
                                              id: episode.mediaUrl,
                                              title: episode.title.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' '),
                                              artUri: Uri.parse(episode.imageUrl),
                                              displayDescription: episode.description,
                                              extras: {
                                                'uuid': episode.uuid,
                                                'userId': episode.userId,
                                                'progress': progress?.inSeconds ?? 0,
                                                'contentType': episode.contentType.name,
                                              },
                                            ),
                                          );
                                          audioHandler.play();
                                        },
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 300),
                                          padding: const EdgeInsets.all(14),
                                          decoration: BoxDecoration(
                                            color: isPlaying
                                                ? AppColors.primary2.withOpacity(0.06)
                                                : Colors.white,
                                            borderRadius: BorderRadius.circular(24),
                                            border: Border.all(
                                              color: isPlaying
                                                  ? AppColors.primary2.withOpacity(0.3)
                                                  : Colors.transparent,
                                              width: 2,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              ClipRRect(
                                                borderRadius: BorderRadius.circular(16),
                                                child: CachedNetworkImage(
                                                  imageUrl: episode.imageUrl,
                                                  width: 56,
                                                  height: 56,
                                                  fit: BoxFit.cover,
                                                  placeholder: (context, url) => Container(
                                                    color: Colors.white,
                                                    child: const Center(
                                                      child: CircularProgressIndicator(
                                                          color: AppColors.primary2),
                                                    ),
                                                  ),
                                                  errorWidget: (context, url, error) =>
                                                      Image.asset(AppImages.noImage),
                                                ),
                                              ),
                                              const SizedBox(width: 16),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      episode.title.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' '),
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.w800,
                                                        fontSize: 15,
                                                        color: isPlaying
                                                            ? AppColors.primary2
                                                            : const Color(0xFF111827),
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      "Episode ${index + 1}",
                                                      style: TextStyle(
                                                        color: isPlaying
                                                            ? AppColors.primary2
                                                                .withOpacity(0.6)
                                                            : Colors.grey.shade500,
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (isPlaying)
                                                const Icon(Icons.graphic_eq_rounded,
                                                    color: AppColors.primary2, size: 24),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 60),
                                ],
                              ),
                            ),
                          ),
                        ],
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
    if (duration.inHours > 0) {
      return "${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
    }
    return "$twoDigitMinutes:$twoDigitSeconds";
  }
}
