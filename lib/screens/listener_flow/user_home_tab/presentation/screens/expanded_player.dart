import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_state.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../../../../../main.dart';
import 'widgets/player_actions.dart';
import 'widgets/player_controls.dart';
import 'widgets/player_header.dart';
import 'widgets/player_info.dart';
import 'widgets/player_progress_bar.dart';
import 'widgets/playing_next_list.dart';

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

  bool _queueInitialized = false;
  List<EpisodeModel> _cachedEpisodes = [];

  @override
  void initState() {
    super.initState();

    final isUserPlan = widget.source == "Plan";

    if (!isUserPlan) {
      final seriesUuid = widget.podcast.userId?.isNotEmpty == true
          ? widget.podcast.userId!
          : widget.podcast.uuid;

      if (seriesUuid.isNotEmpty) {
        final homeState = context.read<HomeBloc>().state;
        final hasEpisodes =
            homeState.podcastEpisodes.containsKey(seriesUuid) &&
            homeState.podcastEpisodes[seriesUuid]!.isNotEmpty;

        if (!hasEpisodes) {
          context.read<HomeBloc>().add(
            GetPodcastEpisodesEvent(uuid: seriesUuid, page: 1),
          );
        }
      }
    }
  }

  void _updateQueueOnce(List<EpisodeModel> episodes) {
    if (_queueInitialized) return;
    if (episodes.isEmpty) return;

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

    final currentQueue = audioHandler.queue.value;
    if (currentQueue.length == newQueue.length) {
      bool identical = true;
      for (int i = 0; i < newQueue.length; i++) {
        if (newQueue[i].id != currentQueue[i].id) {
          identical = false;
          break;
        }
      }
      if (identical) {
        _queueInitialized = true;
        return;
      }
    }

    _queueInitialized = true;
    audioHandler.updateQueue(newQueue);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, profileState) {
        return BlocBuilder<HomeBloc, HomeState>(
          builder: (context, homeState) {
            return StreamBuilder<MediaItem?>(
              stream: audioHandler.mediaItem,
              initialData: audioHandler.mediaItem.value,
              builder: (context, mediaSnapshot) {
                final currentItem = mediaSnapshot.data;

                final activeUuid =
                    currentItem?.extras?['uuid'] ?? widget.podcast.uuid;

                final isFromPlan = widget.source == "Plan";

                final seriesUuid = widget.podcast.userId?.isNotEmpty == true
                    ? widget.podcast.userId!
                    : widget.podcast.uuid;

                final List<EpisodeModel> episodes = [];
                final Set<String> seen = {};

                void add(List<EpisodeModel> list) {
                  for (final e in list) {
                    if (seen.add(e.uuid)) episodes.add(e);
                  }
                }

                if (isFromPlan) {
                  if (profileState.userPlan != null) {
                    add(profileState.userPlan!);
                  }
                } else {
                  if (widget.podcastEpisodes.isNotEmpty) {
                    add(widget.podcastEpisodes);
                  }

                  final paginated = homeState.podcastEpisodes[seriesUuid];

                  if (paginated != null) {
                    add(paginated);
                  }
                }

                if (seen.add(widget.podcast.uuid)) {
                  episodes.insert(0, widget.podcast);
                }

                final displayEpisode = episodes.firstWhere(
                  (e) => e.uuid == activeUuid,
                  orElse: () => widget.podcast,
                );

                final cleanedTitle = displayEpisode.title.replaceAll(
                  RegExp(r'<[^>]*>|&[^;]+;'),
                  ' ',
                );

                _cachedEpisodes = episodes;

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _updateQueueOnce(_cachedEpisodes);
                });

                final isSameMedia = currentItem?.id == displayEpisode.mediaUrl;

                if (!isSameMedia && currentItem == null) {
                  audioHandler.updateMediaItem(
                    MediaItem(
                      id: displayEpisode.mediaUrl,
                      title: cleanedTitle,
                      artUri: Uri.parse(displayEpisode.imageUrl),
                      displayDescription: displayEpisode.description,
                      extras: {
                        'uuid': displayEpisode.uuid,
                        'userId': displayEpisode.userId,
                        'contentType': displayEpisode.contentType.name,
                      },
                    ),
                  );
                }

                return DraggableScrollableSheet(
                  initialChildSize: 0.95,
                  minChildSize: 0.7,
                  maxChildSize: 0.95,
                  builder: (_, scrollController) {
                    return Container(
                      decoration: BoxDecoration(
                        color: theme.scaffoldBackgroundColor,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(44),
                        ),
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
                                color: AppColors.primary2.withValues(alpha: 0.05),
                              ),
                            ),
                          ),
                          NotificationListener<ScrollNotification>(
                            onNotification: (ScrollNotification scrollInfo) {
                              if (scrollInfo.metrics.pixels >=
                                      scrollInfo.metrics.maxScrollExtent -
                                          200 &&
                                  !isFromPlan &&
                                  homeState.podcastEpisodesRequestState !=
                                      RequestState.loading) {
                                final hasMore =
                                    homeState
                                        .podcastEpisodesHasReachedMax[seriesUuid] ==
                                    false;

                                if (hasMore) {
                                  final nextPage =
                                      (homeState
                                              .podcastEpisodesPage[seriesUuid] ??
                                          1) +
                                      1;
                                  context.read<HomeBloc>().add(
                                    GetPodcastEpisodesEvent(
                                      uuid: seriesUuid,
                                      page: nextPage,
                                    ),
                                  );
                                }
                              }
                              return false;
                            },
                            child: ListView(
                              controller: scrollController,
                              padding: const EdgeInsets.fromLTRB(
                                28,
                                20,
                                28,
                                40,
                              ),
                              children: [
                                PlayerHeader(imageUrl: displayEpisode.imageUrl),
                                const SizedBox(height: 40),
                                PlayerInfo(
                                  title: cleanedTitle,
                                  source: widget.source,
                                ),
                                const SizedBox(height: 36),
                                StreamBuilder<Duration>(
                                  stream: audioHandler.player.positionStream,
                                  initialData: audioHandler.player.position,
                                  builder: (context, snapshot) {
                                    final position =
                                        snapshot.data ??
                                        audioHandler.player.position;

                                    final total =
                                        currentItem?.duration ?? Duration.zero;

                                    if (!_dragging &&
                                        total.inMilliseconds > 0) {
                                      _sliderValue =
                                          position.inMilliseconds /
                                          total.inMilliseconds;
                                    }

                                    return PlayerProgressBar(
                                      sliderValue: _sliderValue,
                                      position: position,
                                      total: total,
                                      onChanged: (v) =>
                                          setState(() => _sliderValue = v),
                                      onChangeStart: () => _dragging = true,
                                      onChangeEnd: (v) async {
                                        _dragging = false;
                                        final newPos = Duration(
                                          milliseconds:
                                              (v * total.inMilliseconds)
                                                  .toInt(),
                                        );
                                        await audioHandler.seek(newPos);
                                      },
                                    );
                                  },
                                ),
                                const SizedBox(height: 28),
                                StreamBuilder<PlaybackState>(
                                  stream: audioHandler.playbackState,
                                  initialData: audioHandler.playbackState.value,
                                  builder: (context, snapshot) {
                                    final state = snapshot.data;
                                    final isLoading =
                                        state?.processingState ==
                                            AudioProcessingState.loading ||
                                        state?.processingState ==
                                            AudioProcessingState.buffering;

                                    return PlayerControls(
                                      playing: state?.playing ?? false,
                                      isMediaLoaded: currentItem != null,
                                      isLoading: isLoading,
                                      onTogglePlayback: widget.togglePlayback,
                                      onPlayInitial: () {
                                        audioHandler.updateMediaItem(
                                          MediaItem(
                                            id: displayEpisode.mediaUrl,
                                            title: cleanedTitle,
                                            artUri: Uri.parse(
                                              displayEpisode.imageUrl,
                                            ),
                                            displayDescription:
                                                displayEpisode.description,
                                            extras: {
                                              'uuid': displayEpisode.uuid,
                                              'userId': displayEpisode.userId,
                                              'contentType': displayEpisode
                                                  .contentType
                                                  .name,
                                            },
                                          ),
                                        );
                                        audioHandler.play();
                                      },
                                    );
                                  },
                                ),
                                const SizedBox(height: 48),
                                PlayerActions(
                                  displayEpisode: displayEpisode,
                                  source: widget.source,
                                  cleanedTitle: cleanedTitle,
                                ),
                                const SizedBox(height: 48),
                                PlayingNextList(
                                  episodes: episodes,
                                  activeUuid: activeUuid,
                                ),
                                if (homeState.podcastEpisodesRequestState ==
                                    RequestState.loading)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 20),
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        color: AppColors.primary2,
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 60),
                              ],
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
}
