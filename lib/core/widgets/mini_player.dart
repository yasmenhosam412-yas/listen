import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/utils/system_volume.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:lottie/lottie.dart';

import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/global/sleep_timer_cubit.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/widgets/confetti_celebration.dart';
import 'package:liste/core/widgets/sleep_timer_sheet.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../../main.dart';
import '../../screens/listener_flow/user_home_tab/presentation/screens/expanded_player.dart';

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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
            bottom: widget.bottomPadding + 95,
            right: 12,
            left: 12,
          ),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          height: widget.height,
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.12),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
            border: Border.all(color: theme.dividerColor),
          ),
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

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _header(context, currentMediaItem, playing),
                      const SizedBox(height: AppPadding.small),
                      _progressSection(context, currentMediaItem),
                      _controlsRow(playing, isLoading, currentMediaItem),
                    ],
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
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ExpandedPlayer(
        podcast: widget.podcast,
        togglePlayback: widget.togglePlayback,
        podcastEpisodes: widget.episodes,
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
      if (widget.podcast.uuid == activeUuid) return widget.podcast;
    }
    return widget.episodes.isNotEmpty ? widget.episodes.first : widget.podcast;
  }

  Future<void> _openYoutubeOrExpand(
    BuildContext context,
    MediaItem? currentMediaItem,
  ) async {
    if (!widget.podcast.hasPlayableMedia) {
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

  // ---------------- HEADER ----------------
  Widget _header(
    BuildContext context,
    MediaItem? currentMediaItem,
    bool playing,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: () => _openYoutubeOrExpand(context, currentMediaItem),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: imageUrl.isEmpty
                ? const ColoredBox(
                    color: Color(0xFFE8E8E8),
                    child: SizedBox(
                      width: 50,
                      height: 50,
                      child: Icon(
                        Icons.music_note,
                        color: AppColors.primary2,
                      ),
                    ),
                  )
                : CachedNetworkImage(
                    imageUrl: imageUrl,
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                    memCacheWidth: 100,
                    memCacheHeight: 100,
                    maxWidthDiskCache: 200,
                    maxHeightDiskCache: 200,
                    placeholder: (_, __) => Lottie.asset(AppImages.loading),
                    errorWidget: (_, __, ___) =>
                        const Icon(Icons.music_note, color: AppColors.primary2),
                  ),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style:
                      (isDark
                              ? AppTextStyles.font14White
                              : AppTextStyles.font14Black)
                          .copyWith(fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  isYoutube
                      ? AppTexts.youtubeVideo
                      : (playing ? AppTexts.nowPlaying : AppTexts.paused),
                  style:
                      (isDark
                              ? AppTextStyles.font14White
                              : AppTextStyles.font14Black)
                          .copyWith(
                            fontSize: 11,
                            color: isDark
                                ? Colors.white70
                                : Colors.grey.shade500,
                          ),
                ),
              ],
            ),
          ),

          BlocBuilder<SleepTimerCubit, SleepTimerState>(
            builder: (context, sleepState) {
              return IconButton(
                tooltip: AppTexts.sleepTimerTitle,
                onPressed: () => showSleepTimerSheet(context),
                icon: Icon(
                  Icons.bedtime_outlined,
                  color: sleepState.isActive
                      ? AppColors.primary2
                      : (isDark ? Colors.white70 : Colors.black54),
                  size: 24,
                ),
              );
            },
          ),
          IconButton(
            onPressed: () => _openYoutubeOrExpand(context, currentMediaItem),
            icon: Icon(
              Icons.keyboard_arrow_up_rounded,
              color: isDark ? Colors.white70 : Colors.black54,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- PROGRESS ----------------
  Widget _progressSection(BuildContext context, MediaItem? currentMediaItem) {
    final contentTypeStr = currentMediaItem?.extras?['contentType'] as String?;

    final isYoutube = contentTypeStr == ContentType.youtube.name;

    if (isYoutube) return const SizedBox(height: 10);

    return StreamBuilder<Duration>(
      stream: audioHandler.player.positionStream,
      initialData: audioHandler.player.position,
      builder: (context, posSnapshot) {
        final position = posSnapshot.data ?? audioHandler.player.position;

        final total = currentMediaItem?.duration ?? Duration.zero;

        if (total.inMilliseconds == 0) {
          return const SizedBox(height: 10);
        }

        if (!_isDragging) {
          _sliderValue = position.inMilliseconds / total.inMilliseconds;
        }

        return Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 0),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 0),
                activeTrackColor: AppColors.primary2,
                inactiveTrackColor: AppColors.primary2.withValues(alpha: 0.2),
              ),
              child: Slider(
                value: _sliderValue.clamp(0.0, 1.0),
                onChangeStart: (_) => _isDragging = true,
                onChanged: (v) => setState(() => _sliderValue = v),
                onChangeEnd: (v) async {
                  _isDragging = false;

                  final seekTo = Duration(
                    milliseconds: (v * total.inMilliseconds).toInt(),
                  );

                  await audioHandler.seek(seekTo);
                },
              ),
            ),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatDuration(position),
                    style: const TextStyle(
                      fontSize: 10,
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _formatDuration(total),
                    style: const TextStyle(
                      fontSize: 10,
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _controlsRow(
    bool playing,
    bool isLoading,
    MediaItem? currentMediaItem,
  ) {
    final contentTypeStr = currentMediaItem?.extras?['contentType'] as String?;

    final isYoutube = contentTypeStr == ContentType.youtube.name;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _actionButton(
          icon: isRTL ? Icons.skip_next_rounded : Icons.skip_previous_rounded,
          onPressed: () => audioHandler.skipToPrevious(),
        ),

        _actionButton(
          icon: isRTL ? Icons.forward_5_rounded : Icons.replay_5_rounded,
          onPressed: () async {
            final pos = audioHandler.player.position;
            await audioHandler.seek(pos - const Duration(seconds: 5));
          },
        ),

        if (!isYoutube)
          GestureDetector(
            onTap: isLoading
                ? null
                : () async {
                    if (!widget.podcast.hasPlayableMedia) {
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
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: AppColors.primary2,
                shape: BoxShape.circle,
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
            ),
          ),

        _actionButton(
          icon: isRTL ? Icons.replay_5_rounded : Icons.forward_5_rounded,
          onPressed: () async {
            final pos = audioHandler.player.position;
            await audioHandler.seek(pos + const Duration(seconds: 5));
          },
        ),

        _actionButton(
          icon: isRTL ? Icons.skip_previous_rounded : Icons.skip_next_rounded,
          onPressed: () => audioHandler.skipToNext(),
        ),
      ],
    );
  }

  Widget _actionButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      icon: Icon(icon, color: AppColors.primary2, size: 26),
      onPressed: onPressed,
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "${d.inHours > 0 ? '${d.inHours}:' : ''}$minutes:$seconds";
  }
}
