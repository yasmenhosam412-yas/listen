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

class MiniPlayer extends StatefulWidget {
  final EpisodeModel podcast;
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
          child: StreamBuilder<PlaybackState>(
            stream: audioHandler.playbackState,
            builder: (context, snapshot) {
              final state = snapshot.data;
              final playing = state?.playing ?? false;

              return Column(
                children: [
                  _header(context),
                  StreamBuilder<Duration>(
                    stream: audioHandler.player.positionStream,
                    builder: (context, posSnapshot) {
                      final position =
                          posSnapshot.data ?? audioHandler.player.position;
                      final total =
                          audioHandler.mediaItem.value?.duration ??
                          Duration.zero;

                      if (!_isDragging && total.inMilliseconds > 0) {
                        _sliderValue =
                            (position.inMilliseconds / total.inMilliseconds)
                                .clamp(0.0, 1.0);
                      }

                      return Column(
                        children: [
                          Slider(
                            value: _sliderValue.clamp(0.0, 1.0),
                            onChangeStart: (_) => _isDragging = true,
                            onChanged: (val) =>
                                setState(() => _sliderValue = val),
                            onChangeEnd: (val) async {
                              _isDragging = false;
                              await audioHandler.seek(
                                Duration(
                                  milliseconds: (val * total.inMilliseconds)
                                      .toInt(),
                                ),
                              );
                            },
                            activeColor: Colors.white,
                            inactiveColor: Colors.white54,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _formatProgress(position, total),
                                style: AppTextStyles.font14White,
                              ),
                              GestureDetector(
                                onTap: () async {
                                  _currentSpeedIndex =
                                      (_currentSpeedIndex + 1) %
                                      _speedOptions.length;
                                  _playbackSpeed =
                                      _speedOptions[_currentSpeedIndex];
                                  await audioHandler.setSpeed(_playbackSpeed);
                                  setState(() {});
                                },
                                child: Text(
                                  "${_playbackSpeed}x",
                                  style: AppTextStyles.font14White,
                                ),
                              ),
                            ],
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
                        icon: const Icon(Icons.replay_5, color: Colors.white),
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
                        icon: const Icon(Icons.forward_5, color: Colors.white),
                        onPressed: () async {
                          final pos = audioHandler.player.position;
                          final total =
                              audioHandler.mediaItem.value?.duration ??
                              Duration.zero;
                          await audioHandler.seek(
                            pos + const Duration(seconds: 5) > total
                                ? total
                                : pos + const Duration(seconds: 5),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Row(
      children: [
        if (widget.podcast.description.isNotEmpty) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: CachedNetworkImage(
              imageUrl: widget.podcast.imageUrl,
              width: 85,
              height: 85,
              fit: BoxFit.cover,
              placeholder: (_, __) => Lottie.asset(AppImages.loading),
              errorWidget: (_, __, ___) =>
                  const Icon(Icons.error_outline, color: Colors.white),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 85,
            width: MediaQuery.sizeOf(context).width * 0.6,
            child: SingleChildScrollView(
              child: Html(
                data: widget.podcast.description,
                style: {
                  "body": Style(color: Colors.white, fontSize: FontSize(14)),
                },
              ),
            ),
          ),
        ] else ...[
          Expanded(
            child: Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: CachedNetworkImage(
                  imageUrl: widget.podcast.imageUrl,
                  width: 85,
                  height: 85,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Lottie.asset(AppImages.loading),
                  errorWidget: (_, __, ___) =>
                      const Icon(Icons.error_outline, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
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
