import 'dart:async';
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
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/widgets/confetti_celebration.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../../../../../main.dart';
import 'widgets/player_actions.dart';
import 'widgets/player_controls.dart';
import 'widgets/player_header.dart';
import 'widgets/player_info.dart';
import 'widgets/player_progress_bar.dart';
import 'home_page_utils.dart';
import 'widgets/player_speed_presets.dart';
import 'widgets/player_theme.dart';
import 'widgets/bubble_pop_activity.dart';
import 'widgets/driver_mode_view.dart';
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
  bool _isYoutubeOverlayVisible = false;

  bool _queueInitialized = false;
  int _lastRequestedPage = -1; // تحسين: تتبع آخر صفحة تم طلبها
  Timer? _loadMoreDebounce;
  String? _lastQueueSyncSig;
  StreamSubscription<PlaybackState>? _playbackSub;
  bool _showConfetti = false;
  String? _confettiEpisodeUuid;
  bool _driverMode = false;

  String _seriesCacheKey(HomeState homeState) {
    final id = widget.podcast.uuid.trim();
    final uid = (widget.podcast.userId ?? '').trim();
    if (id.isNotEmpty && (homeState.podcastEpisodes[id]?.isNotEmpty ?? false)) {
      return id;
    }
    if (uid.isNotEmpty &&
        uid != id &&
        (homeState.podcastEpisodes[uid]?.isNotEmpty ?? false)) {
      return uid;
    }
    if (id.isNotEmpty) return id;
    if (uid.isNotEmpty) return uid;
    return id;
  }

  List<EpisodeModel> _orderEpisodesLikeCurrentQueue(List<EpisodeModel> episodes) {
    final current = audioHandler.queue.value;
    if (current.isEmpty || episodes.isEmpty) return episodes;

    final byUuid = <String, EpisodeModel>{};
    for (final e in episodes) {
      byUuid[e.uuid] = e;
    }

    final ordered = <EpisodeModel>[];
    final used = <String>{};

    for (final item in current) {
      final uuid = item.extras?['uuid'] as String? ?? '';
      if (uuid.isEmpty) continue;
      final ep = byUuid[uuid];
      if (ep != null) {
        ordered.add(ep);
        used.add(uuid);
      }
    }

    for (final e in episodes) {
      if (!used.contains(e.uuid)) {
        ordered.add(e);
        used.add(e.uuid);
      }
    }

    return ordered;
  }

  void _scheduleQueueSyncIfNeeded(List<EpisodeModel> episodes) {
    if (episodes.isEmpty) return;
    final ordered = _orderEpisodesLikeCurrentQueue(episodes);
    final sig = (ordered.map((e) => e.uuid).toList()..sort()).join(',');
    if (_lastQueueSyncSig == sig) return;
    _lastQueueSyncSig = sig;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _updateQueueOnce(ordered);
    });
  }

  @override
  void initState() {
    super.initState();

    final isUserPlan = widget.source == "Plan";

    if (!isUserPlan) {
      final homeState = context.read<HomeBloc>().state;
      final seriesKey = _seriesCacheKey(homeState);

      if (seriesKey.isNotEmpty) {
        final hasEpisodes =
            homeState.podcastEpisodes[seriesKey]?.isNotEmpty ?? false;

        if (!hasEpisodes) {
          _lastRequestedPage = 1;
          context.read<HomeBloc>().add(
            GetPodcastEpisodesEvent(uuid: seriesKey, page: 1),
          );
        } else {
          _lastRequestedPage = homeState.podcastEpisodesPage[seriesKey] ?? 1;
        }
      }
    }

    _playbackSub = audioHandler.playbackState.listen((state) {
      if (state.processingState != AudioProcessingState.completed) return;
      final uuid = audioHandler.mediaItem.value?.extras?['uuid'] as String?;
      if (uuid == null || uuid.isEmpty) return;
      if (!ConfettiCelebrationLayer.shouldPlay(uuid)) return;
      if (!mounted) return;
      setState(() {
        _showConfetti = true;
        _confettiEpisodeUuid = uuid;
      });
    });
  }

  @override
  void dispose() {
    _loadMoreDebounce?.cancel();
    _playbackSub?.cancel();
    super.dispose();
  }

  void _updateQueueOnce(List<EpisodeModel> episodes) {
    if (episodes.isEmpty) return;

    final ordered = _orderEpisodesLikeCurrentQueue(episodes);
    final currentQueue = audioHandler.queue.value;
    final newIds = ordered.map((e) => e.mediaUrl).toList();
    final oldIds = currentQueue.map((e) => e.id).toList();
    if (oldIds.isNotEmpty &&
        newIds.length == oldIds.length &&
        _listEqualsIds(oldIds, newIds)) {
      _queueInitialized = true;
      return;
    }

    if (_queueInitialized && currentQueue.length == ordered.length) return;

    final newQueue = ordered
        .map(
          (e) => MediaItem(
            id: e.mediaUrl,
            title: e.title.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' '),
            artUri: e.imageUrl.isNotEmpty ? Uri.tryParse(e.imageUrl) : null,
            displayDescription: e.description,
            extras: {
              'uuid': e.uuid,
              'userId': e.userId,
              'contentType': e.contentType.name,
              'source': _normalizeSource(_resolveEpisodeSource(e)),
            },
          ),
        )
        .toList();

    _queueInitialized = true;
    audioHandler.updateQueue(newQueue);
  }

  bool _listEqualsIds(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  String _resolveEpisodeSource(EpisodeModel episode, {MediaItem? currentItem}) {
    final episodeSource = episode.source?.trim();
    if (episodeSource != null && episodeSource.isNotEmpty) {
      return episodeSource;
    }
    final mediaSource = currentItem?.extras?['source'] as String?;
    if (mediaSource != null && mediaSource.trim().isNotEmpty) {
      return mediaSource.trim();
    }
    return widget.source;
  }

  String _normalizeSource(String source) {
    final normalized = source.trim();
    if (normalized.toLowerCase().contains('publish')) {
      return "Published";
    }
    return normalized;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, profileState) {
        return BlocBuilder<HomeBloc, HomeState>(
          builder: (context, homeState) {
            return StreamBuilder<MediaItem?>(
              stream: audioHandler.mediaItem,
              initialData: audioHandler.mediaItem.value,
              builder: (context, mediaSnapshot) {
                final currentItem = mediaSnapshot.data;
                final activeUuid = currentItem?.extras?['uuid'] ?? widget.podcast.uuid;
                final isFromPlan = widget.source == "Plan";

                final seriesKey = _seriesCacheKey(homeState);

                final List<EpisodeModel> episodes = [];
                final Set<String> seen = {};

                void addEpisodes(List<EpisodeModel> list) {
                  for (final e in list) {
                    if (seen.add(e.uuid)) episodes.add(e);
                  }
                }

                if (isFromPlan) {
                  if (profileState.userPlan != null) addEpisodes(profileState.userPlan!);
                } else {
                  if (widget.podcastEpisodes.isNotEmpty) addEpisodes(widget.podcastEpisodes);
                  final paginated = homeState.podcastEpisodes[seriesKey];
                  if (paginated != null) addEpisodes(paginated);
                }

                if (seen.add(widget.podcast.uuid)) {
                  episodes.insert(0, widget.podcast);
                }

                final displayEpisode = episodes.firstWhere(
                  (e) => e.uuid == activeUuid,
                  orElse: () => widget.podcast,
                );
                final isYoutubeEpisode =
                    displayEpisode.contentType == ContentType.youtube &&
                    displayEpisode.mediaUrl.trim().isNotEmpty;

                if (isYoutubeEpisode && !_isYoutubeOverlayVisible) {
                  _isYoutubeOverlayVisible = true;
                  WidgetsBinding.instance.addPostFrameCallback((_) async {
                    if (!mounted) return;
                    await showDialog<void>(
                      context: context,
                      builder:
                          (context) =>
                              VideoOverlay(activeVideoEpisode: displayEpisode),
                    );
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                  });
                }
                if (isYoutubeEpisode) {
                  return const SizedBox.shrink();
                }

                final cleanedTitle = displayEpisode.title.replaceAll(
                  RegExp(r'<[^>]*>|&[^;]+;'),
                  ' ',
                );
                final resolvedSource = _normalizeSource(
                  _resolveEpisodeSource(displayEpisode, currentItem: currentItem),
                );

                _scheduleQueueSyncIfNeeded(episodes);

                final isSameMedia = currentItem?.id == displayEpisode.mediaUrl;

                if (!isSameMedia && currentItem == null) {
                  audioHandler.updateMediaItem(
                    MediaItem(
                      id: displayEpisode.mediaUrl,
                      title: cleanedTitle,
                      artUri: displayEpisode.imageUrl.isNotEmpty ? Uri.tryParse(displayEpisode.imageUrl) : null,
                      displayDescription: displayEpisode.description,
                      extras: {
                        'uuid': displayEpisode.uuid,
                        'userId': displayEpisode.userId,
                        'contentType': displayEpisode.contentType.name,
                        'source': resolvedSource,
                      },
                    ),
                  );
                }

                void playInitial() {
                  audioHandler.updateMediaItem(
                    MediaItem(
                      id: displayEpisode.mediaUrl,
                      title: cleanedTitle,
                      artUri: displayEpisode.imageUrl.isNotEmpty
                          ? Uri.tryParse(displayEpisode.imageUrl)
                          : null,
                      displayDescription: displayEpisode.description,
                      extras: {
                        'uuid': displayEpisode.uuid,
                        'userId': displayEpisode.userId,
                        'contentType': displayEpisode.contentType.name,
                        'source': resolvedSource,
                      },
                    ),
                  );
                  audioHandler.play();
                }

                if (_driverMode) {
                  return StreamBuilder<PlaybackState>(
                    stream: audioHandler.playbackState,
                    initialData: audioHandler.playbackState.value,
                    builder: (context, snapshot) {
                      final state = snapshot.data;
                      final isLoading =
                          state?.processingState ==
                              AudioProcessingState.loading ||
                          state?.processingState ==
                              AudioProcessingState.buffering;
                      return DriverModeView(
                        title: cleanedTitle,
                        imageUrl: displayEpisode.imageUrl,
                        playing: state?.playing ?? false,
                        isLoading: isLoading,
                        isMediaLoaded: currentItem != null,
                        onTogglePlayback: widget.togglePlayback,
                        onPlayInitial: playInitial,
                        onExit: () => setState(() => _driverMode = false),
                      );
                    },
                  );
                }

                return DraggableScrollableSheet(
                  initialChildSize: 0.95,
                  minChildSize: 0.7,
                  maxChildSize: 0.95,
                  builder: (_, scrollController) {
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: PlayerTheme.sheetGradient,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(32),
                        ),
                      ),
                      child: Stack(
                        children: [
                          NotificationListener<ScrollNotification>(
                            onNotification: (ScrollNotification scrollInfo) {
                              if (isFromPlan) return false;
                              if (homeState.podcastEpisodesRequestState ==
                                  RequestState.loading) {
                                return false;
                              }

                              final maxExtent =
                                  scrollInfo.metrics.maxScrollExtent;
                              if (maxExtent < 500) return false;

                              final nearBottom = scrollInfo.metrics.pixels >=
                                  maxExtent - 220;
                              if (!nearBottom) return false;

                              final hasMore = homeState
                                      .podcastEpisodesHasReachedMax[
                                  seriesKey] ==
                                  false;
                              final nextPage =
                                  (homeState.podcastEpisodesPage[seriesKey] ??
                                          1) +
                                      1;

                              if (hasMore && nextPage > _lastRequestedPage) {
                                _loadMoreDebounce?.cancel();
                                _loadMoreDebounce = Timer(
                                  const Duration(milliseconds: 300),
                                  () {
                                    if (!mounted) return;
                                    final state = context.read<HomeBloc>().state;
                                    if (state.podcastEpisodesRequestState ==
                                        RequestState.loading) {
                                      return;
                                    }
                                    _lastRequestedPage = nextPage;
                                    context.read<HomeBloc>().add(
                                      GetPodcastEpisodesEvent(
                                        uuid: seriesKey,
                                        page: nextPage,
                                      ),
                                    );
                                  },
                                );
                              }
                              return false;
                            },
                            child: ListView(
                              controller: scrollController,
                              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                              children: [
                                PlayerHeader(
                                  imageUrl: displayEpisode.imageUrl,
                                  isQuran: isQuranEpisode(displayEpisode),
                                ),
                                const SizedBox(height: 28),
                                PlayerInfo(
                                  title: cleanedTitle,
                                  source: widget.source,
                                ),
                                const SizedBox(height: 28),
                                StreamBuilder<Duration>(
                                  stream: audioHandler.player.positionStream,
                                  initialData: audioHandler.player.position,
                                  builder: (context, snapshot) {
                                    final position = snapshot.data ?? audioHandler.player.position;
                                    final total = currentItem?.duration ?? Duration.zero;

                                    if (!_dragging && total.inMilliseconds > 0) {
                                      _sliderValue = position.inMilliseconds / total.inMilliseconds;
                                    }

                                    return PlayerProgressBar(
                                      sliderValue: _sliderValue,
                                      position: position,
                                      total: total,
                                      onChanged: (v) => setState(() => _sliderValue = v),
                                      onChangeStart: () => _dragging = true,
                                      onChangeEnd: (v) async {
                                        _dragging = false;
                                        final newPos = Duration(
                                          milliseconds: (v * total.inMilliseconds).toInt(),
                                        );
                                        await audioHandler.seek(newPos);
                                      },
                                    );
                                  },
                                ),
                                const SizedBox(height: 24),
                                StreamBuilder<PlaybackState>(
                                  stream: audioHandler.playbackState,
                                  initialData: audioHandler.playbackState.value,
                                  builder: (context, snapshot) {
                                    final state = snapshot.data;
                                    final isLoading = state?.processingState == AudioProcessingState.loading ||
                                        state?.processingState == AudioProcessingState.buffering;

                                    return PlayerControls(
                                      playing: state?.playing ?? false,
                                      isMediaLoaded: currentItem != null,
                                      isLoading: isLoading,
                                      onTogglePlayback: widget.togglePlayback,
                                      onPlayInitial: playInitial,
                                    );
                                  },
                                ),
                                const SizedBox(height: 16),
                                DriverModeEntryChip(
                                  onTap: () =>
                                      setState(() => _driverMode = true),
                                ),
                                const SizedBox(height: 20),
                                const PlayerSpeedPresets(),
                                const SizedBox(height: 28),
                                PlayerActions(
                                  displayEpisode: displayEpisode,
                                  source: resolvedSource,
                                  cleanedTitle: cleanedTitle,
                                ),
                                const SizedBox(height: 32),
                                const BubblePopActivity(),
                                const SizedBox(height: 32),
                                PlayingNextList(
                                  episodes: episodes,
                                  activeUuid: activeUuid,
                                ),
                                if (homeState.podcastEpisodesRequestState == RequestState.loading)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 20),
                                    child: Center(
                                      child: CircularProgressIndicator(color: AppColors.primary2),
                                    ),
                                  ),
                                const SizedBox(height: 60),
                              ],
                            ),
                          ),
                          if (_showConfetti)
                            Positioned.fill(
                              child: ConfettiCelebrationLayer(
                                episodeUuid: _confettiEpisodeUuid,
                                onFinished: () {
                                  if (!mounted) return;
                                  setState(() => _showConfetti = false);
                                },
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
