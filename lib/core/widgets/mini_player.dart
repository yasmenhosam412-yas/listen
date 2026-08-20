import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/system_volume.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/global/sleep_timer_cubit.dart';
import 'package:liste/core/global/playback_speed_cubit.dart';
import 'package:liste/core/widgets/confetti_celebration.dart';
import 'package:liste/core/widgets/nav_shape.dart';
import 'package:liste/core/widgets/sleep_timer_sheet.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/player_theme.dart';
import 'package:liste/main.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/expanded_player.dart';

class MiniPlayer extends StatefulWidget {
  final EpisodeModel podcast;
  final List<EpisodeModel> episodes;
  final VoidCallback togglePlayback;
  final double bottomPadding;
  final double height;
  final VoidCallback? onHide;
  final String source;

  const MiniPlayer({
    super.key,
    required this.podcast,
    required this.togglePlayback,
    required this.bottomPadding,
    required this.height,
    this.onHide,
    required this.episodes,
    required this.source,
  });

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  double _dragOffset = 0;
  double _sliderValue = 0;
  bool _isDragging = false;
  StreamSubscription<PlaybackState>? _playbackSub;

  bool get isRTL => Directionality.of(context) == TextDirection.rtl;

  @override
  void initState() {
    super.initState();
    _playbackSub = audioHandler.playbackState.listen(_onPlaybackStateChanged);
  }

  @override
  void dispose() {
    _playbackSub?.cancel();
    super.dispose();
  }

  void _onPlaybackStateChanged(PlaybackState state) {
    if (state.processingState != AudioProcessingState.completed) return;

    final uuid = audioHandler.mediaItem.value?.extras?['uuid'] as String?;
    if (uuid == null || uuid.isEmpty || !mounted) return;

    showConfettiCelebration(context, episodeUuid: uuid);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragUpdate: (details) {
        setState(() {
          _dragOffset += details.delta.dy;
          if (_dragOffset < 0) _dragOffset = 0;
        });
      },
      onVerticalDragEnd: (details) {
        if (_dragOffset > widget.height / 2 ||
            (details.primaryVelocity != null &&
                details.primaryVelocity! > 500)) {
          widget.onHide?.call();
        }
        setState(() => _dragOffset = 0);
      },
      child: Align(
        alignment: Alignment.bottomCenter,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _dragOffset, 0),
          margin: EdgeInsets.only(
            bottom: ListenerBottomNavBar.clearance(widget.bottomPadding),
            right: 14,
            left: 14,
          ),
          height: widget.height,
          child: StreamBuilder<MediaItem?>(
            stream: audioHandler.mediaItem,
            initialData: audioHandler.mediaItem.value,
            builder: (context, mediaSnapshot) {
              final currentMediaItem = mediaSnapshot.data;

              return StreamBuilder<PlaybackState>(
                stream: audioHandler.playbackState,
                initialData: audioHandler.playbackState.value,
                builder: (context, snapshot) {
                  final state = snapshot.data;
                  final playing = state?.playing ?? false;
                  final processingState = state?.processingState;
                  final isLoading =
                      processingState == AudioProcessingState.loading ||
                      processingState == AudioProcessingState.buffering;

                  return DecoratedBox(
                    decoration: BoxDecoration(
                      color: PlayerTheme.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: PlayerTheme.hairline),
                      boxShadow: PlayerTheme.miniShadow,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Column(
                        children: [
                          _topProgress(currentMediaItem),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
                              child: Column(
                                children: [
                                  _mainRow(
                                    context,
                                    currentMediaItem,
                                    playing,
                                    isLoading,
                                  ),
                                  const Spacer(),
                                  _transportRow(isLoading, playing, currentMediaItem),
                                  const SizedBox(height: 4),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  void _expandPlayer(BuildContext context) {
    final homeState = context.read<HomeBloc>().state;
    final merged = <EpisodeModel>[];
    final seen = <String>{};
    void addAll(List<EpisodeModel>? list) {
      if (list == null) return;
      for (final episode in list) {
        if (episode.uuid.isEmpty || !seen.add(episode.uuid)) continue;
        merged.add(episode);
      }
    }

    addAll(widget.episodes);
    addAll(homeState.podcastEpisodes[(widget.podcast.userId ?? '').trim()]);
    addAll(homeState.podcastEpisodes[widget.podcast.uuid]);
    for (final list in homeState.podcastEpisodes.values) {
      if (list.any((e) => e.uuid == widget.podcast.uuid)) {
        addAll(list);
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ExpandedPlayer(
        podcast: widget.podcast,
        togglePlayback: widget.togglePlayback,
        podcastEpisodes: merged.isNotEmpty ? merged : widget.episodes,
        source: widget.source,
      ),
    );
  }

  EpisodeModel _resolveActiveEpisode(MediaItem? currentMediaItem) {
    final activeUuid = currentMediaItem?.extras?['uuid'] as String?;
    if (activeUuid != null && activeUuid.isNotEmpty) {
      for (final ep in widget.episodes) {
        if (ep.uuid == activeUuid) return ep;
      }
      if (widget.podcast.uuid == activeUuid && widget.podcast.hasPlayableMedia) {
        return widget.podcast;
      }
    }

    if (currentMediaItem != null && currentMediaItem.id.trim().isNotEmpty) {
      final contentTypeName = currentMediaItem.extras?['contentType'] as String?;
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
        uuid: activeUuid ?? '',
        title: currentMediaItem.title,
        description: currentMediaItem.displayDescription ?? '',
        mediaUrl: currentMediaItem.id,
        imageUrl: currentMediaItem.artUri?.toString() ?? '',
        source: currentMediaItem.extras?['source'] as String?,
        userId: currentMediaItem.extras?['userId'] as String?,
        contentType: contentType,
      );
    }

    if (widget.podcast.hasPlayableMedia) return widget.podcast;
    for (final ep in widget.episodes) {
      if (ep.hasPlayableMedia) return ep;
    }
    return widget.podcast;
  }

  bool _canControlPlayback(MediaItem? currentMediaItem) {
    if (_resolveActiveEpisode(currentMediaItem).hasPlayableMedia) return true;
    return currentMediaItem != null && currentMediaItem.id.trim().isNotEmpty;
  }

  Future<void> _openYoutubeOrExpand(
    BuildContext context,
    MediaItem? currentMediaItem,
  ) async {
    if (!_canControlPlayback(currentMediaItem)) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }
    final activeEpisode = _resolveActiveEpisode(currentMediaItem);
    final isYoutubeEpisode =
        activeEpisode.contentType == ContentType.youtube &&
        activeEpisode.mediaUrl.trim().isNotEmpty;
    if (isYoutubeEpisode) {
      await showDialog<void>(
        context: context,
        builder: (context) => VideoOverlay(activeVideoEpisode: activeEpisode),
      );
      return;
    }
    _expandPlayer(context);
  }

  Widget _topProgress(MediaItem? currentMediaItem) {
    final contentTypeStr = currentMediaItem?.extras?['contentType'] as String?;
    final isYoutube = contentTypeStr == ContentType.youtube.name;
    if (isYoutube) {
      return Container(height: 3, color: PlayerTheme.hairline);
    }

    return StreamBuilder<Duration>(
      stream: audioHandler.player.positionStream,
      initialData: audioHandler.player.position,
      builder: (context, posSnapshot) {
        final position = posSnapshot.data ?? audioHandler.player.position;
        final total = currentMediaItem?.duration ?? Duration.zero;

        if (total.inMilliseconds == 0) {
          return Container(height: 3, color: PlayerTheme.hairline);
        }

        if (!_isDragging) {
          _sliderValue = position.inMilliseconds / total.inMilliseconds;
        }

        return GestureDetector(
          onHorizontalDragStart: (_) => _isDragging = true,
          onHorizontalDragUpdate: (d) {
            final box = context.findRenderObject() as RenderBox?;
            if (box == null) return;
            final w = box.size.width;
            if (w <= 0) return;
            setState(() {
              _sliderValue = (_sliderValue + d.delta.dx / w).clamp(0.0, 1.0);
            });
          },
          onHorizontalDragEnd: (_) async {
            _isDragging = false;
            final seekTo = Duration(
              milliseconds: (_sliderValue * total.inMilliseconds).toInt(),
            );
            await audioHandler.seek(seekTo);
          },
          onTapDown: (d) async {
            final box = context.findRenderObject() as RenderBox?;
            if (box == null) return;
            final w = box.size.width;
            if (w <= 0) return;
            final v = (d.localPosition.dx / w).clamp(0.0, 1.0);
            setState(() => _sliderValue = v);
            await audioHandler.seek(
              Duration(milliseconds: (v * total.inMilliseconds).toInt()),
            );
          },
          child: SizedBox(
            height: 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(color: AppColors.primary2.withValues(alpha: 0.12)),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: _sliderValue.clamp(0.0, 1.0),
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: PlayerTheme.playGradient,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _mainRow(
    BuildContext context,
    MediaItem? currentMediaItem,
    bool playing,
    bool isLoading,
  ) {
    var rawArt = (currentMediaItem?.artUri?.toString() ?? widget.podcast.imageUrl).trim();
    if (currentMediaItem == null && widget.episodes.isNotEmpty) {
      final firstEp = widget.episodes.first;
      if (firstEp.imageUrl.trim().isNotEmpty) {
        rawArt = firstEp.imageUrl.trim();
      }
    }
    final imageUrl = rawArt.isEmpty
        ? ''
        : NetworkImageUrlOptimizer.optimize(rawArt, NetworkImagePreset.thumb);

    String title = (currentMediaItem?.title ?? widget.podcast.title).replaceAll(
      RegExp(r'<[^>]*>|&[^;]+;'),
      ' ',
    );
    if (currentMediaItem == null && widget.episodes.isNotEmpty) {
      final firstEp = widget.episodes.first;
      if (firstEp.title.isNotEmpty) title = firstEp.title;
    }

    final contentTypeStr = currentMediaItem?.extras?['contentType'] as String?;
    final isYoutube = contentTypeStr == ContentType.youtube.name;
    final statusLabel = isYoutube
        ? AppTexts.youtubeVideo
        : (playing ? AppTexts.nowPlaying : AppTexts.paused);

    return InkWell(
      onTap: () => _openYoutubeOrExpand(context, currentMediaItem),
      borderRadius: BorderRadius.circular(14),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: imageUrl.isEmpty
                ? const ColoredBox(
                    color: Color(0xFFE8F0F8),
                    child: SizedBox(
                      width: 54,
                      height: 54,
                      child: Icon(
                        Icons.graphic_eq_rounded,
                        color: AppColors.primary2,
                        size: 26,
                      ),
                    ),
                  )
                : CachedNetworkImage(
                    imageUrl: imageUrl,
                    width: 54,
                    height: 54,
                    fit: BoxFit.cover,
                    memCacheWidth: 108,
                    memCacheHeight: 108,
                    placeholder: (_, __) => const ColoredBox(
                      color: Color(0xFFE8F0F8),
                      child: SizedBox(width: 54, height: 54),
                    ),
                    errorWidget: (_, __, ___) => const ColoredBox(
                      color: Color(0xFFE8F0F8),
                      child: SizedBox(
                        width: 54,
                        height: 54,
                        child: Icon(
                          Icons.graphic_eq_rounded,
                          color: AppColors.primary2,
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: PlayerTheme.ink,
                    height: 1.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: playing
                        ? AppColors.primary2.withValues(alpha: 0.1)
                        : PlayerTheme.canvas,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: playing ? AppColors.primary2 : PlayerTheme.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          BlocBuilder<PlaybackSpeedCubit, PlaybackSpeedState>(
            builder: (context, speedState) {
              if (speedState.speed == 1.0) return const SizedBox.shrink();
              final label = speedState.speed == speedState.speed.roundToDouble()
                  ? '${speedState.speed.toInt()}x'
                  : '${speedState.speed}x';
              return Padding(
                padding: const EdgeInsets.only(right: 2),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary2.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary2,
                    ),
                  ),
                ),
              );
            },
          ),
          BlocBuilder<SleepTimerCubit, SleepTimerState>(
            builder: (context, sleepState) {
              return IconButton(
                tooltip: AppTexts.sleepTimerTitle,
                visualDensity: VisualDensity.compact,
                onPressed: () => showSleepTimerSheet(context),
                icon: Icon(
                  Icons.nightlight_round,
                  color: sleepState.isActive
                      ? AppColors.primary2
                      : PlayerTheme.inkMuted,
                  size: 20,
                ),
              );
            },
          ),
          _playButton(isLoading, playing, currentMediaItem),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => _openYoutubeOrExpand(context, currentMediaItem),
            icon: Icon(
              Icons.open_in_full_rounded,
              color: PlayerTheme.inkMuted,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _playButton(bool isLoading, bool playing, MediaItem? currentMediaItem) {
    final contentTypeStr = currentMediaItem?.extras?['contentType'] as String?;
    final isYoutube = contentTypeStr == ContentType.youtube.name;
    if (isYoutube) return const SizedBox(width: 8);

    return GestureDetector(
      onTap: isLoading
          ? null
          : () async {
              if (!_canControlPlayback(currentMediaItem)) {
                Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
                return;
              }
              if (!playing) {
                final vol = await SystemVolume.getVolume();
                if (vol <= 0.0) {
                  Toasts.displayToast(
                    AppTexts.maxVolume,
                    backGround: Colors.orange,
                  );
                  return;
                }
              }
              widget.togglePlayback();
            },
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          gradient: PlayerTheme.playGradient,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x402172B3),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Icon(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 26,
                ),
        ),
      ),
    );
  }

  Widget _transportRow(
    bool isLoading,
    bool playing,
    MediaItem? currentMediaItem,
  ) {
    final contentTypeStr = currentMediaItem?.extras?['contentType'] as String?;
    final isYoutube = contentTypeStr == ContentType.youtube.name;
    if (isYoutube) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: PlayerTheme.canvas,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _transportIcon(
            isRTL ? Icons.skip_next_rounded : Icons.skip_previous_rounded,
            () => audioHandler.skipToPrevious(),
          ),
          _transportIcon(
            isRTL ? Icons.forward_5_rounded : Icons.replay_5_rounded,
            () async {
              final pos = audioHandler.player.position;
              await audioHandler.seek(pos - const Duration(seconds: 5));
            },
          ),
          StreamBuilder<Duration>(
            stream: audioHandler.player.positionStream,
            initialData: audioHandler.player.position,
            builder: (context, posSnapshot) {
              final position = posSnapshot.data ?? audioHandler.player.position;
              final total = currentMediaItem?.duration ?? Duration.zero;
              return Text(
                '${_formatDuration(position)} / ${_formatDuration(total)}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: PlayerTheme.inkMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              );
            },
          ),
          _transportIcon(
            isRTL ? Icons.replay_5_rounded : Icons.forward_5_rounded,
            () async {
              final pos = audioHandler.player.position;
              await audioHandler.seek(pos + const Duration(seconds: 5));
            },
          ),
          _transportIcon(
            isRTL ? Icons.skip_previous_rounded : Icons.skip_next_rounded,
            () => audioHandler.skipToNext(),
          ),
        ],
      ),
    );
  }

  Widget _transportIcon(IconData icon, VoidCallback onPressed) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, color: AppColors.primary2, size: 22),
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "${d.inHours > 0 ? '${d.inHours}:' : ''}$minutes:$seconds";
  }
}
