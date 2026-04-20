import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_state.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
import 'package:liste/core/utils/app_text_styles.dart';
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
            title: e.title,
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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: color ?? Colors.white, size: 24),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileBloc, ProfileState>(
      buildWhen: (previous, current) => previous.episodes != current.episodes,
      builder: (context, profileState) {
        return BlocBuilder<HomeBloc, HomeState>(
          buildWhen: (previous, current) =>
              previous.podcastEpisodes != current.podcastEpisodes ||
              previous.podcastEpisodesRequestState !=
                  current.podcastEpisodesRequestState,
          builder: (context, homeState) {
            return StreamBuilder<MediaItem?>(
              stream: audioHandler.mediaItem,
              builder: (context, mediaSnapshot) {
                final currentItem = mediaSnapshot.data;
                final currentUuid =
                    currentItem?.extras?['uuid'] ?? widget.podcast.uuid;
                final seriesUuid =
                    widget.podcast.userId != null &&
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

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _updateQueue(episodes);
                });

                return DraggableScrollableSheet(
                  initialChildSize: 0.95,
                  minChildSize: 0.6,
                  maxChildSize: 0.95,
                  builder: (_, controller) {
                    return Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF2C3E50), AppColors.primary2],
                        ),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(40),
                        ),
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            child: Container(
                              width: 40,
                              height: 5,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: NotificationListener<ScrollNotification>(
                              onNotification: (notification) {
                                if (notification is ScrollUpdateNotification) {
                                  _onScroll(notification.metrics, seriesUuid);
                                }
                                return false;
                              },
                              child: ListView(
                                controller: controller,
                                cacheExtent: 1000,
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  0,
                                  24,
                                  40,
                                ),
                                children: [
                                  Center(
                                    child: Container(
                                      width:
                                          MediaQuery.sizeOf(context).width *
                                          0.85,
                                      height:
                                          MediaQuery.sizeOf(context).width *
                                          0.85,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(30),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.4,
                                            ),
                                            blurRadius: 25,
                                            offset: const Offset(0, 15),
                                          ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(30),
                                        child: CachedNetworkImage(
                                          imageUrl:
                                              currentItem?.artUri?.toString() ??
                                              widget.podcast.imageUrl,
                                          fit: BoxFit.cover,
                                          memCacheHeight: 800,
                                          memCacheWidth: 800,
                                          placeholder: (context, url) =>
                                              Container(
                                                color: Colors.white10,
                                                child: const Center(
                                                  child:
                                                      CircularProgressIndicator(
                                                        color: Colors.white70,
                                                      ),
                                                ),
                                              ),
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
                                      fontWeight: FontWeight.w800,
                                      fontSize: 24,
                                      letterSpacing: 0.5,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 12),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxHeight: 120,
                                    ),
                                    child: SingleChildScrollView(
                                      child: Html(
                                        data:
                                            currentItem?.displayDescription ??
                                            widget.podcast.description,
                                        style: {
                                          "body": Style(
                                            color: Colors.white.withValues(
                                              alpha: 0.7,
                                            ),
                                            fontSize: FontSize(15),
                                            textAlign: TextAlign.center,
                                            margin: Margins.zero,
                                            padding: HtmlPaddings.zero,
                                            lineHeight: const LineHeight(1.5),
                                          ),
                                        },
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 30),
                                  StreamBuilder<Duration>(
                                    stream: audioHandler.player.positionStream,
                                    builder: (context, snapshot) {
                                      final position =
                                          snapshot.data ??
                                          audioHandler.player.position;
                                      final total =
                                          currentItem?.duration ??
                                          Duration.zero;

                                      if (!_dragging &&
                                          total.inMilliseconds > 0) {
                                        _sliderValue =
                                            (position.inMilliseconds /
                                                    total.inMilliseconds)
                                                .clamp(0.0, 1.0);
                                      }

                                      return Column(
                                        children: [
                                          SliderTheme(
                                            data: SliderTheme.of(context).copyWith(
                                              trackHeight: 6,
                                              thumbShape:
                                                  const RoundSliderThumbShape(
                                                    enabledThumbRadius: 10,
                                                  ),
                                              overlayShape:
                                                  const RoundSliderOverlayShape(
                                                    overlayRadius: 20,
                                                  ),
                                              activeTrackColor: Colors.white,
                                              inactiveTrackColor: Colors.white
                                                  .withValues(alpha: 0.2),
                                              thumbColor: Colors.white,
                                            ),
                                            child: Slider(
                                              min: 0,
                                              max: 1,
                                              value: _sliderValue.clamp(0, 1),
                                              onChangeStart: (_) =>
                                                  _dragging = true,
                                              onChanged: (value) => setState(
                                                () => _sliderValue = value,
                                              ),
                                              onChangeEnd: (value) async {
                                                _dragging = false;
                                                final newPos = Duration(
                                                  milliseconds:
                                                      (value *
                                                              total
                                                                  .inMilliseconds)
                                                          .toInt(),
                                                );
                                                await audioHandler.seek(newPos);
                                              },
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 22,
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  _formatDuration(position),
                                                  style: TextStyle(
                                                    color: Colors.white
                                                        .withValues(alpha: 0.6),
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                Text(
                                                  _formatDuration(total),
                                                  style: TextStyle(
                                                    color: Colors.white
                                                        .withValues(alpha: 0.6),
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 20),
                                  StreamBuilder<PlaybackState>(
                                    stream: audioHandler.playbackState,
                                    builder: (context, snapshot) {
                                      final playing =
                                          snapshot.data?.playing ?? false;
                                      return Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          IconButton(
                                            icon: const Icon(
                                              Icons.skip_previous_rounded,
                                              color: Colors.white,
                                              size: 45,
                                            ),
                                            onPressed: () =>
                                                audioHandler.skipToPrevious(),
                                          ),
                                          const SizedBox(width: 10),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.replay_10_rounded,
                                              color: Colors.white,
                                              size: 35,
                                            ),
                                            onPressed: () async {
                                              final pos =
                                                  audioHandler.player.position;
                                              await audioHandler.seek(
                                                pos -
                                                    const Duration(seconds: 10),
                                              );
                                            },
                                          ),
                                          const SizedBox(width: 10),
                                          GestureDetector(
                                            onTap: widget.togglePlayback,
                                            child: Container(
                                              height: 55,
                                              width: 55,
                                              decoration: const BoxDecoration(
                                                color: Colors.white,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                playing
                                                    ? Icons.pause_rounded
                                                    : Icons.play_arrow_rounded,
                                                size: 40,
                                                color: AppColors.primary2,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.forward_10_rounded,
                                              color: Colors.white,
                                              size: 35,
                                            ),
                                            onPressed: () async {
                                              final pos =
                                                  audioHandler.player.position;
                                              await audioHandler.seek(
                                                pos +
                                                    const Duration(seconds: 10),
                                              );
                                            },
                                          ),
                                          const SizedBox(width: 10),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.skip_next_rounded,
                                              color: Colors.white,
                                              size: 45,
                                            ),
                                            onPressed: () =>
                                                audioHandler.skipToNext(),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 40),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: [
                                      _actionButton(Icons.share_rounded, () {
                                        final currentUuid =
                                            currentItem?.extras?['uuid'] ??
                                            widget.podcast.uuid ??
                                            '';
                                        if (currentUuid.isNotEmpty) {
                                          final link =
                                              "https://liste-2556d.web.app/redirect.html?uuid=$currentUuid";
                                          Share.share(link);
                                        }
                                      }, AppTexts.share),
                                      _actionButton(Icons.favorite, () {
                                        final currentEpisode = episodes
                                            .firstWhere(
                                              (e) => e.uuid == currentUuid,
                                              orElse: () => widget.podcast,
                                            );

                                        context.read<FavBloc>().add(
                                          ToggleFavEvent(
                                            episode: EpisodeModel(
                                              uuid: currentEpisode.uuid,
                                              title: currentEpisode.title,
                                              description:
                                                  currentEpisode.description,
                                              mediaUrl: currentEpisode.mediaUrl,
                                              imageUrl: currentEpisode.imageUrl,
                                              source:
                                                  (currentEpisode.source !=
                                                          null &&
                                                      currentEpisode
                                                          .source!
                                                          .isNotEmpty)
                                                  ? currentEpisode.source
                                                  : widget.source,
                                              contentType:
                                                  currentEpisode.contentType,
                                              userId: currentEpisode.userId,
                                            ),
                                            podcastSerisec: [],
                                          ),
                                        );
                                      }, AppTexts.addToFav),
                                      DownloadButton(
                                        fileUrl:
                                            currentItem?.id ??
                                            widget.podcast.mediaUrl,
                                        fileName:
                                            '${currentItem?.title ?? widget.podcast.title}.mp3',
                                      ),
                                      _actionButton(
                                        Icons.playlist_add_rounded,
                                        () {
                                          final currentEpisode = episodes
                                              .firstWhere(
                                                (e) => e.uuid == currentUuid,
                                                orElse: () => widget.podcast,
                                              );
                                          context.read<ProfileBloc>().add(
                                            SaveUserPlanEvent(
                                              currentEpisode,
                                              uid: FirebaseAuth
                                                  .instance
                                                  .currentUser!
                                                  .uid,
                                            ),
                                          );
                                        },
                                        AppTexts.addToPlan,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 40),
                                  const Divider(
                                    color: Colors.white12,
                                    thickness: 1.5,
                                  ),
                                  const SizedBox(height: 25),
                                  Text(
                                    AppTexts.allEpisodes,
                                    style: AppTextStyles.font16White.copyWith(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 20,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount:
                                        episodes.length +
                                        (homeState.podcastEpisodesRequestState ==
                                                RequestState.loading
                                            ? 1
                                            : 0),
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 16),
                                    itemBuilder: (context, index) {
                                      if (index >= episodes.length) {
                                        return const Center(
                                          child: Padding(
                                            padding: EdgeInsets.symmetric(
                                              vertical: 20,
                                            ),
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                            ),
                                          ),
                                        );
                                      }
                                      final episode = episodes[index];
                                      final isPlaying =
                                          episode.uuid == currentUuid;

                                      return GestureDetector(
                                        onTap: () async {
                                          if (isPlaying) return;
                                          final progress =
                                              await PodcastProgressStore()
                                                  .getProgress(episode.uuid);
                                          audioHandler.updateMediaItem(
                                            MediaItem(
                                              id: episode.mediaUrl,
                                              title: episode.title,
                                              artUri: Uri.parse(
                                                episode.imageUrl,
                                              ),
                                              displayDescription:
                                                  episode.description,
                                              extras: {
                                                'uuid': episode.uuid,
                                                'userId': episode.userId,
                                                'progress':
                                                    progress?.inSeconds ?? 0,
                                                'contentType':
                                                    episode.contentType.name,
                                              },
                                            ),
                                          );
                                          audioHandler.play();
                                        },
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 300,
                                          ),
                                          padding: const EdgeInsets.all(14),
                                          decoration: BoxDecoration(
                                            color: isPlaying
                                                ? Colors.white.withValues(
                                                    alpha: 0.12,
                                                  )
                                                : Colors.white.withValues(
                                                    alpha: 0.04,
                                                  ),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            border: isPlaying
                                                ? Border.all(
                                                    color: Colors.white
                                                        .withValues(alpha: 0.2),
                                                  )
                                                : null,
                                          ),
                                          child: Row(
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                child: CachedNetworkImage(
                                                  imageUrl: episode.imageUrl,
                                                  width: 60,
                                                  height: 60,
                                                  fit: BoxFit.cover,
                                                  memCacheHeight: 180,
                                                  memCacheWidth: 180,
                                                  placeholder: (context, url) =>
                                                      Container(
                                                        color: Colors.white10,
                                                        child: const Center(
                                                          child: SizedBox(
                                                            width: 20,
                                                            height: 20,
                                                            child:
                                                                CircularProgressIndicator(
                                                                  strokeWidth:
                                                                      2,
                                                                  color: Colors
                                                                      .white70,
                                                                ),
                                                          ),
                                                        ),
                                                      ),
                                                  errorWidget:
                                                      (context, url, error) =>
                                                          Image.asset(
                                                            AppImages.noImage,
                                                          ),
                                                ),
                                              ),
                                              const SizedBox(width: 16),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      episode.title,
                                                      style: AppTextStyles
                                                          .font14White
                                                          .copyWith(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 15,
                                                          ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 6),
                                                    Text(
                                                      episode.description
                                                          .replaceAll(
                                                            RegExp(
                                                              r'<[^>]*>|&[^;]+;',
                                                            ),
                                                            ' ',
                                                          ),
                                                      style: AppTextStyles
                                                          .font14White
                                                          .copyWith(
                                                            color: Colors.white
                                                                .withValues(
                                                                  alpha: 0.5,
                                                                ),
                                                            fontSize: 12,
                                                          ),
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (isPlaying)
                                                const Icon(
                                                  Icons.graphic_eq_rounded,
                                                  color: Colors.white,
                                                  size: 24,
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
