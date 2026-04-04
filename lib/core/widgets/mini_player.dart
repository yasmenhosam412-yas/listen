import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:lottie/lottie.dart';

import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_text_styles.dart';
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

  const MiniPlayer({
    super.key,
    required this.podcast,
    required this.togglePlayback,
    required this.bottomPadding,
    required this.height,
    this.onHide,
    required this.episodes,
  });

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  double _dragOffset = 0;
  double _sliderValue = 0;
  bool _isDragging = false;

  double _playbackSpeed = 1.0;
  final List<double> _speedOptions = [1.0, 1.5, 2.0];
  int _currentSpeedIndex = 0;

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
            bottom: widget.bottomPadding + 90,
            right: 15,
            left: 15,
          ),
          padding: const EdgeInsets.all(12),
          height: widget.height,
          decoration: BoxDecoration(
            color: AppColors.primary2,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: StreamBuilder<MediaItem?>(
            stream: audioHandler.mediaItem,
            builder: (context, mediaSnapshot) {
              final currentMediaItem = mediaSnapshot.data;

              return StreamBuilder<PlaybackState>(
                stream: audioHandler.playbackState,
                builder: (context, snapshot) {
                  final state = snapshot.data;
                  final playing = state?.playing ?? false;

                  return Column(
                    children: [
                      _header(context, currentMediaItem),
                      StreamBuilder<Duration>(
                        stream: audioHandler.player.positionStream,
                        builder: (context, posSnapshot) {
                          final position =
                              posSnapshot.data ?? audioHandler.player.position;
                          final total =
                              currentMediaItem?.duration ?? Duration.zero;

                          if (!_isDragging && total.inMilliseconds > 0) {
                            _sliderValue =
                                (position.inMilliseconds / total.inMilliseconds)
                                    .clamp(0.0, 1.0);
                          }

                          return Column(
                            children: [
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 2,
                                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                                  activeTrackColor: Colors.white,
                                  inactiveTrackColor: Colors.white24,
                                  thumbColor: Colors.white,
                                ),
                                child: Slider(
                                  value: _sliderValue.clamp(0.0, 1.0),
                                  onChangeStart: (_) => _isDragging = true,
                                  onChanged: (val) =>
                                      setState(() => _sliderValue = val),
                                  onChangeEnd: (val) async {
                                    _isDragging = false;
                                    final seekTo = Duration(
                                      milliseconds: (val * total.inMilliseconds)
                                          .toInt(),
                                    );
                                    await audioHandler.seek(seekTo);
                                  },
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _formatProgress(position, total),
                                      style: AppTextStyles.font14White.copyWith(fontSize: 12),
                                    ),
                                    GestureDetector(
                                      onTap: () async {
                                        _currentSpeedIndex =
                                            (_currentSpeedIndex + 1) %
                                            _speedOptions.length;
                                        _playbackSpeed =
                                            _speedOptions[_currentSpeedIndex];
                                        await audioHandler.setSpeed(
                                          _playbackSpeed,
                                        );
                                        setState(() {});
                                      },
                                      child: Text(
                                        "${_playbackSpeed}x",
                                        style: AppTextStyles.font14White.copyWith(fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.skip_previous,
                              color: Colors.white,
                            ),
                            onPressed: () => audioHandler.skipToPrevious(),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.replay_5,
                              color: Colors.white,
                            ),
                            onPressed: () async {
                              final pos = audioHandler.player.position;
                              await audioHandler.seek(
                                pos - const Duration(seconds: 5),
                              );
                            },
                          ),
                          IconButton(
                            icon: Icon(
                              playing ? Icons.pause_circle : Icons.play_circle,
                              color: Colors.white,
                              size: 35,
                            ),
                            onPressed: widget.togglePlayback,
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.forward_5,
                              color: Colors.white,
                            ),
                            onPressed: () async {
                              final pos = audioHandler.player.position;
                              final total =
                                  currentMediaItem?.duration ?? Duration.zero;
                              await audioHandler.seek(
                                pos + const Duration(seconds: 5) > total
                                    ? total
                                    : pos + const Duration(seconds: 5),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.skip_next,
                              color: Colors.white,
                            ),
                            onPressed: () => audioHandler.skipToNext(),
                          ),
                        ],
                      ),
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

  Widget _header(BuildContext context, MediaItem? currentMediaItem) {
    final imageUrl =
        currentMediaItem?.artUri?.toString() ?? widget.podcast.imageUrl;
    final description =
        currentMediaItem?.displayDescription ?? widget.podcast.description;

    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            width: 60,
            height: 60,
            fit: BoxFit.cover,
            placeholder: (_, __) => Lottie.asset(AppImages.loading),
            errorWidget: (_, __, ___) =>
                const Icon(Icons.error_outline, color: Colors.white),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                currentMediaItem?.title ?? widget.podcast.title,
                style: AppTextStyles.font14White.copyWith(fontWeight: FontWeight.bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (description.isNotEmpty)
                SizedBox(
                  height: 40,
                  child: Html(
                    data: description,
                    style: {
                      "body": Style(
                        color: Colors.white70,
                        fontSize: FontSize(12),
                        margin: Margins.zero,
                        padding: HtmlPaddings.zero,
                        maxLines: 2,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                    },
                  ),
                ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => ExpandedPlayer(
                podcast: widget.podcast,
                togglePlayback: widget.togglePlayback,
                podcastEpidsodes: widget.episodes,
              ),
            );
          },
          icon: const Icon(Icons.expand_less_outlined, color: Colors.white),
          tooltip: "Expand",
        ),
      ],
    );
  }

  String _formatProgress(Duration position, Duration total) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');

    String format(Duration d) {
      final hours = d.inHours;
      final minutes = d.inMinutes.remainder(60);
      final seconds = d.inSeconds.remainder(60);

      if (hours > 0) {
        return "${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}";
      } else {
        return "${twoDigits(minutes)}:${twoDigits(seconds)}";
      }
    }

    return "${format(position)} / ${format(total)}";
  }
}
