import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_state.dart';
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
  final List<double> _speedOptions = [0.5, 1.0, 1.5, 2.0];
  int _currentSpeedIndex = 1;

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
            bottom: widget.bottomPadding + 95,
            right: 12,
            left: 12,
          ),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          height: widget.height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
            border: Border.all(color: Colors.grey),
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
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _header(context, currentMediaItem, playing),
                      const SizedBox(height: AppPadding.medium),
                      _progressSection(currentMediaItem),
                      _controlsRow(playing, currentMediaItem),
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

  Widget _transcriptButton(BuildContext context, MediaItem? currentMediaItem) {
    return SizedBox(
      width: double.infinity,
      height: 32,
      child: OutlinedButton.icon(
        onPressed: () => _showTranscriptDialog(context, currentMediaItem),
        icon: const Icon(Icons.description_outlined, size: 16),
        label: Text(
          "Show Transcript",
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary2,
          side: const BorderSide(color: AppColors.primary2, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }

  void _showTranscriptDialog(
    BuildContext context,
    MediaItem? currentMediaItem,
  ) {
    final uuid = widget.podcast.uuid;
    final homeBloc = context.read<HomeBloc>();
    homeBloc.add(GetPodcastEpisodeEvent(uuid: uuid));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => BlocProvider.value(
        value: homeBloc,
        child: DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) => BlocBuilder<HomeBloc, HomeState>(
            builder: (context, state) {
              return Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      AppTexts.fullEpisodeScript,
                      style: AppTextStyles.font16Black.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: state.transcriptRequestState == RequestState.loading
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary2,
                            ),
                          )
                        : ListView(
                            controller: scrollController,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            children: [
                              Text(
                                (state.currentTranscript != null &&
                                        state.currentTranscript!.isNotEmpty)
                                    ? state.currentTranscript!
                                    : "Transcript not available for this episode.",
                                style: const TextStyle(
                                  fontSize: 15,
                                  height: 1.6,
                                ),
                              ),
                              const SizedBox(height: 40),
                            ],
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    MediaItem? currentMediaItem,
    bool playing,
  ) {
    final imageUrl =
        currentMediaItem?.artUri?.toString() ?? widget.podcast.imageUrl;

    return InkWell(
      onTap: () => _expandPlayer(context),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: imageUrl,
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Lottie.asset(AppImages.loading),
                    errorWidget: (_, __, ___) =>
                        const Icon(Icons.music_note, color: AppColors.primary2),
                  ),
                ),
              ),
              if (playing)
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.graphic_eq_rounded,
                      size: 12,
                      color: AppColors.primary2,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentMediaItem?.title ?? widget.podcast.title,
                  style: AppTextStyles.font14Black.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  playing ? "Now Playing" : "Paused",
                  style: AppTextStyles.font14Black.copyWith(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _expandPlayer(context),
            icon: const Icon(
              Icons.keyboard_arrow_up_rounded,
              color: Colors.black54,
              size: 28,
            ),
            tooltip: "Expand",
          ),
        ],
      ),
    );
  }

  Widget _progressSection(MediaItem? currentMediaItem) {
    return StreamBuilder<Duration>(
      stream: audioHandler.player.positionStream,
      builder: (context, posSnapshot) {
        final position = posSnapshot.data ?? audioHandler.player.position;
        final total = currentMediaItem?.duration ?? Duration.zero;

        if (!_isDragging && total.inMilliseconds > 0) {
          _sliderValue = (position.inMilliseconds / total.inMilliseconds).clamp(
            0.0,
            1.0,
          );
        }

        return Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 0),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 0),
                activeTrackColor: AppColors.primary2,
                inactiveTrackColor: AppColors.primary2.withOpacity(0.1),
                trackShape: const RectangularSliderTrackShape(),
              ),
              child: Slider(
                value: _sliderValue.clamp(0.0, 1.0),
                onChangeStart: (_) => _isDragging = true,
                onChanged: (val) => setState(() => _sliderValue = val),
                onChangeEnd: (val) async {
                  _isDragging = false;
                  final seekTo = Duration(
                    milliseconds: (val * total.inMilliseconds).toInt(),
                  );
                  await audioHandler.seek(seekTo);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2),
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

  Widget _controlsRow(bool playing, MediaItem? currentMediaItem) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _actionButton(
          icon: Icons.skip_previous_rounded,
          onPressed: () => audioHandler.skipToPrevious(),
        ),
        _actionButton(
          icon: Icons.replay_5_rounded,
          onPressed: () async {
            final pos = audioHandler.player.position;
            await audioHandler.seek(pos - const Duration(seconds: 5));
          },
        ),
        GestureDetector(
          onTap: widget.togglePlayback,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: AppColors.primary2,
              shape: BoxShape.circle,
            ),
            child: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ),
        _actionButton(
          icon: Icons.forward_5_rounded,
          onPressed: () async {
            final pos = audioHandler.player.position;
            final total = currentMediaItem?.duration ?? Duration.zero;
            await audioHandler.seek(
              pos + const Duration(seconds: 5) > total
                  ? total
                  : pos + const Duration(seconds: 5),
            );
          },
        ),
        _actionButton(
          icon: Icons.skip_next_rounded,
          onPressed: () => audioHandler.skipToNext(),
        ),
        _speedButton(),
      ],
    );
  }

  Widget _actionButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, color: Colors.black87, size: 24),
      onPressed: onPressed,
    );
  }

  Widget _speedButton() {
    return GestureDetector(
      onTap: () async {
        _currentSpeedIndex = (_currentSpeedIndex + 1) % _speedOptions.length;
        _playbackSpeed = _speedOptions[_currentSpeedIndex];
        await audioHandler.setSpeed(_playbackSpeed);
        setState(() {});
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: AppColors.primary2.withOpacity(0.08),
        ),
        child: Text(
          "${_playbackSpeed}x",
          style: TextStyle(
            color: AppColors.primary2,
            fontSize: 11,
            fontWeight: FontWeight.bold,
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
      builder: (_) => ExpandedPlayer(
        podcast: widget.podcast,
        togglePlayback: widget.togglePlayback,
        podcastEpidsodes: widget.episodes,
      ),
    );
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);

    if (hours > 0) {
      return "${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}";
    }
    return "${twoDigits(minutes)}:${twoDigits(seconds)}";
  }
}
