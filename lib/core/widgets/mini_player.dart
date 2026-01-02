import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:liste/core/global/audio_player.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:lottie/lottie.dart';

class MiniPlayer extends StatefulWidget {
  final EpisodeModel podcast;
  final Duration? podcastDuration;
  final bool isPlaying;
  final Function() togglePlayback;
  final double bottomPadding;
  final double height;
  final VoidCallback? onHide;

  const MiniPlayer({
    super.key,
    required this.podcast,
    required this.isPlaying,
    required this.togglePlayback,
    required this.bottomPadding,
    required this.height,
    this.podcastDuration,
    this.onHide,
  });

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  double _dragOffset = 0;
  double _playbackSpeed = 1.0;
  final List<double> _speedOptions = [1.0, 1.5, 2.0];
  int _currentSpeedIndex = 0;

  double _sliderValue = 0.0;
  bool _isDragging = false;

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
          if (mounted) widget.onHide?.call();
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
            bottom: widget.bottomPadding + 90,
            right: 15,
            left: 15,
          ),
          padding: const EdgeInsets.all(12),
          width: double.infinity,
          height: widget.height,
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
              (widget.podcast.description.isNotEmpty)
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: CachedNetworkImage(
                            imageUrl: widget.podcast.imageUrl,
                            width: 85,
                            height: 85,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => const Icon(
                              Icons.error_outline,
                              color: Colors.white,
                            ),
                            placeholder: (_, __) =>
                                Lottie.asset(AppImages.loading),
                          ),
                        ),
                        SizedBox(
                          height: 85,
                          width: MediaQuery.sizeOf(context).width * 0.6,
                          child: SingleChildScrollView(
                            child: Html(
                              data: widget.podcast.description,
                              style: {
                                "body": Style(
                                  color: Colors.white,
                                  fontSize: FontSize(14),
                                ),
                              },
                            ),
                          ),
                        ),
                      ],
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: CachedNetworkImage(
                        imageUrl: widget.podcast.imageUrl,
                        width: 85,
                        height: 85,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const Icon(
                          Icons.error_outline,
                          color: Colors.white,
                        ),
                        placeholder: (_, __) => Lottie.asset(AppImages.loading),
                      ),
                    ),
              StreamBuilder<Duration>(
                stream: GlobalAudioPlayer.instance.positionStream,
                builder: (context, snapshot) {
                  final position = snapshot.data ?? Duration.zero;
                  final total = widget.podcastDuration ?? Duration.zero;

                  if (!_isDragging) {
                    _sliderValue = total.inMilliseconds == 0
                        ? 0
                        : position.inMilliseconds / total.inMilliseconds;
                  }

                  return Column(
                    children: [
                      Slider(
                        value: _sliderValue.clamp(0.0, 1.0),
                        onChangeStart: (_) => _isDragging = true,
                        onChanged: (val) {
                          setState(() => _sliderValue = val);
                        },
                        onChangeEnd: (val) async {
                          _isDragging = false;
                          final seekPos = Duration(
                            milliseconds: (val * (total.inMilliseconds))
                                .toInt(),
                          );
                          await GlobalAudioPlayer.instance.seek(seekPos);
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
                              await GlobalAudioPlayer.instance.setSpeed(
                                _playbackSpeed,
                              );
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
                      final pos = await GlobalAudioPlayer.instance
                          .getPosition();
                      final newPos = pos - const Duration(seconds: 5);
                      await GlobalAudioPlayer.instance.seek(
                        newPos < Duration.zero ? Duration.zero : newPos,
                      );
                    },
                  ),
                  IconButton(
                    icon: widget.isPlaying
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
                    onPressed: widget.togglePlayback,
                  ),
                  IconButton(
                    icon: const Icon(Icons.forward_5, color: Colors.white),
                    onPressed: () async {
                      final pos = await GlobalAudioPlayer.instance
                          .getPosition();
                      final duration = widget.podcastDuration ?? Duration.zero;
                      await GlobalAudioPlayer.instance.seek(
                        pos + const Duration(seconds: 5) > duration
                            ? duration
                            : pos + const Duration(seconds: 5),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatProgress(Duration position, Duration total) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');

    final posHours = position.inHours;
    final posMinutes = position.inMinutes.remainder(60);
    final posSeconds = position.inSeconds.remainder(60);

    final totalHours = total.inHours;
    final totalMinutes = total.inMinutes.remainder(60);
    final totalSeconds = total.inSeconds.remainder(60);

    String posString = posHours > 0
        ? "${twoDigits(posHours)}:${twoDigits(posMinutes)}:${twoDigits(posSeconds)}"
        : "${twoDigits(posMinutes)}:${twoDigits(posSeconds)}";

    String totalString = totalHours > 0
        ? "${twoDigits(totalHours)}:${twoDigits(totalMinutes)}:${twoDigits(totalSeconds)}"
        : "${twoDigits(totalMinutes)}:${twoDigits(totalSeconds)}";

    return "$posString / $totalString";
  }
}
