import 'dart:math' as math;

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../../../../../core/utils/enums.dart';

class VideoOverlay extends StatefulWidget {
  final EpisodeModel activeVideoEpisode;

  /// Retro TV frame. Defaults to [useTelevisionChromeFor] so only real YouTube
  /// URLs get the cabinet UI; plain MP4/HLS episodes use [televisionChrome] false.
  final bool useTelevisionChrome;

  VideoOverlay({
    super.key,
    required this.activeVideoEpisode,
    bool? useTelevisionChrome,
  }) : useTelevisionChrome =
            useTelevisionChrome ?? useTelevisionChromeFor(activeVideoEpisode);

  /// True when [mediaUrl] is a YouTube watch / youtu.be link (TV UI only for these).
  static bool useTelevisionChromeFor(EpisodeModel ep) {
    final id = YoutubePlayer.convertUrlToId(ep.mediaUrl.trim());
    return id != null && id.isNotEmpty;
  }

  static Future<void> show(
    BuildContext context,
    EpisodeModel episode, {
    bool? useTelevisionChrome,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      useSafeArea: false,
      builder: (_) => VideoOverlay(
        activeVideoEpisode: episode,
        useTelevisionChrome: useTelevisionChrome,
      ),
    );
  }

  @override
  State<VideoOverlay> createState() => _VideoOverlayState();
}

class _VideoOverlayState extends State<VideoOverlay> {
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;
  YoutubePlayerController? _youtubeController;
  bool _isInitialized = false;
  bool _initFailed = false;
  bool _locked = false;

  bool _episodeUsesYoutubePlayer(EpisodeModel ep) {
    final id = YoutubePlayer.convertUrlToId(ep.mediaUrl.trim());
    return id != null && id.isNotEmpty;
  }

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    final ep = widget.activeVideoEpisode;
    if (_episodeUsesYoutubePlayer(ep)) {
      final videoId = YoutubePlayer.convertUrlToId(ep.mediaUrl.trim());
      if (videoId == null || videoId.isEmpty) {
        if (mounted) setState(() => _initFailed = true);
        return;
      }
      _youtubeController = YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          enableCaption: false,
          showLiveFullscreenButton: false,
        ),
      );
      if (mounted) setState(() => _isInitialized = true);
    } else if (ep.contentType == ContentType.video) {
      _videoPlayerController = VideoPlayerController.networkUrl(
        Uri.parse(ep.mediaUrl),
      );
      try {
        await _videoPlayerController!.initialize();
        _chewieController = ChewieController(
          videoPlayerController: _videoPlayerController!,
          autoPlay: true,
          looping: false,
          aspectRatio: _videoPlayerController!.value.aspectRatio,
          materialProgressColors: ChewieProgressColors(
            playedColor: AppColors.primary2,
            handleColor: AppColors.amber,
            backgroundColor: Colors.white.withValues(alpha: 0.15),
            bufferedColor: AppColors.primary.withValues(alpha: 0.45),
          ),
          placeholder: _buildChewiePlaceholder(),
        );
        if (mounted) setState(() => _isInitialized = true);
      } catch (e) {
        debugPrint("Error initializing video player: $e");
        if (mounted) setState(() => _initFailed = true);
      }
    } else {
      if (mounted) setState(() => _initFailed = true);
    }
  }

  Widget _buildChewiePlaceholder() {
    return Container(
      color: const Color(0xFF020203),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.amber,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Preparing playback…',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _close() {
    Navigator.of(context).maybePop();
  }

  Widget _buildPlainFullscreen(
    BuildContext context,
    double maxPlayerH,
    bool isYoutube,
  ) {
    final ep = widget.activeVideoEpisode;
    final screen = MediaQuery.sizeOf(context);
    final playerMaxH = math.max(maxPlayerH, screen.height * 0.72);

    return PopScope(
      canPop: !_locked,
      child: Material(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _locked ? null : _close,
              child: ColoredBox(color: Colors.black.withValues(alpha: 0.92)),
            ),
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: _TopControlBar(
                      episode: ep,
                      isYoutube: isYoutube,
                      locked: _locked,
                      onToggleLock: () => setState(() => _locked = !_locked),
                      onClose: _close,
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 960),
                          child: _buildScreenContent(context, playerMaxH, isYoutube),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                    child: Text(
                      _locked
                          ? 'Locked — tap lock to unlock or power to exit.'
                          : 'Tap dimmed area to close, or use power.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 11,
                        height: 1.35,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _videoPlayerController?.dispose();
    _chewieController?.dispose();
    _youtubeController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ep = widget.activeVideoEpisode;
    final isYoutube = _episodeUsesYoutubePlayer(ep);
    final screen = MediaQuery.sizeOf(context);
    final maxPlayerH = screen.height * 0.5;

    if (!widget.useTelevisionChrome) {
      return _buildPlainFullscreen(context, maxPlayerH, isYoutube);
    }

    return PopScope(
      canPop: !_locked,
      child: Material(
        color: Colors.transparent,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _locked ? null : _close,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.25),
                    radius: 1.15,
                    colors: [
                      Colors.black.withValues(alpha: 0.55),
                      Colors.black.withValues(alpha: 0.88),
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 520),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _TopControlBar(
                          episode: ep,
                          isYoutube: isYoutube,
                          locked: _locked,
                          onToggleLock: () =>
                              setState(() => _locked = !_locked),
                          onClose: _close,
                        ),
                        const SizedBox(height: 10),
                        _TvCabinet(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _TvSpeakerGrille(),
                              const SizedBox(height: 8),
                              _TvInnerBezel(
                                child: _buildScreenContent(
                                  context,
                                  maxPlayerH,
                                  isYoutube,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _TvBrandStripe(),
                            ],
                          ),
                        ),
                        _TvStand(),
                        const SizedBox(height: 8),
                        _HintBar(locked: _locked),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScreenContent(
    BuildContext context,
    double maxPlayerH,
    bool isYoutube,
  ) {
    if (_initFailed) {
      return _buildErrorState();
    }
    if (!_isInitialized) {
      return _buildLoadingState(isYoutube);
    }

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxHeight: maxPlayerH),
      color: Colors.black,
      child: isYoutube
          ? AspectRatio(
              aspectRatio: 16 / 9,
              child: Builder(
                builder: (context) {
                  final barColors = ProgressBarColors(
                    playedColor: AppColors.amber,
                    handleColor: AppColors.amberTwo,
                    bufferedColor: Colors.white.withValues(alpha: 0.35),
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                  );
                  return YoutubePlayer(
                    controller: _youtubeController!,
                    showVideoProgressIndicator: true,
                    progressIndicatorColor: AppColors.amber,
                    progressColors: barColors,
                    bottomActions: [
                      const SizedBox(width: 14),
                      const CurrentPosition(),
                      const SizedBox(width: 8),
                      ProgressBar(isExpanded: true, colors: barColors),
                      const RemainingDuration(),
                      const PlaybackSpeedButton(),
                    ],
                  );
                },
              ),
            )
          : AspectRatio(
              aspectRatio: _chewieController!.aspectRatio ?? (16 / 9),
              child: Chewie(controller: _chewieController!),
            ),
    );
  }

  Widget _buildLoadingState(bool isYoutube) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0a0c10), Color(0xFF151922)],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 44,
              height: 44,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: AppColors.amber,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              isYoutube ? 'Tuning channel…' : 'Loading signal…',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Please wait',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ColoredBox(
        color: const Color(0xFF12080c),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.signal_wifi_bad_rounded,
              size: 40,
              color: AppColors.redBlood.withValues(alpha: 0.85),
            ),
            const SizedBox(height: 12),
            Text(
              AppTexts.noSignal,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppTexts.couldNotOpenThisVideo,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopControlBar extends StatelessWidget {
  final EpisodeModel episode;
  final bool isYoutube;
  final bool locked;
  final VoidCallback onToggleLock;
  final VoidCallback onClose;

  const _TopControlBar({
    required this.episode,
    required this.isYoutube,
    required this.locked,
    required this.onToggleLock,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withValues(alpha: 0.06),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          _SourceBadge(isYoutube: isYoutube),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              episode.title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
                height: 1.2,
                letterSpacing: -0.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Tooltip(
            message: locked
                ? 'Unlock — tap dimmed area outside to close'
                : 'Lock — ignore taps outside; use ✕ to close',
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onToggleLock,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: locked
                        ? AppColors.amber.withValues(alpha: 0.22)
                        : Colors.white.withValues(alpha: 0.08),
                    border: Border.all(
                      color: locked
                          ? AppColors.amber.withValues(alpha: 0.55)
                          : Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Icon(
                    locked ? Icons.lock_rounded : Icons.lock_open_rounded,
                    color: locked ? AppColors.amber : Colors.white70,
                    size: 22,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onClose,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: AppColors.redBlood.withValues(alpha: 0.2),
                  border: Border.all(
                    color: AppColors.redBlood.withValues(alpha: 0.45),
                  ),
                ),
                child: const Icon(
                  Icons.power_settings_new_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Outer wood / metal TV cabinet.
class _TvCabinet extends StatelessWidget {
  final Widget child;

  const _TvCabinet({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3d2818), Color(0xFF1c120c), Color(0xFF2a1a12)],
          stops: [0.0, 0.45, 1.0],
        ),
        border: Border.all(color: const Color(0xFF0a0604), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
          BoxShadow(
            color: AppColors.amber.withValues(alpha: 0.08),
            blurRadius: 40,
            spreadRadius: -6,
          ),
        ],
      ),
      child: child,
    );
  }
}

class _TvSpeakerGrille extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        14,
        (i) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

/// Inner black frame around the glass / panel.
class _TvInnerBezel extends StatelessWidget {
  final Widget child;

  const _TvInnerBezel({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF020203),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(8), child: child),
    );
  }
}

class _TvBrandStripe extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Text(
      'LISTEN',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.2),
        fontWeight: FontWeight.w900,
        fontSize: 11,
        letterSpacing: 6,
      ),
    );
  }
}

class _TvStand extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 4),
        Container(
          width: 120,
          height: 10,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
            gradient: LinearGradient(
              colors: [
                const Color(0xFF2a2a2a),
                Colors.grey.shade900,
                const Color(0xFF2a2a2a),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
        ),
        Container(
          width: 180,
          height: 8,
          decoration: BoxDecoration(
            color: const Color(0xFF383838),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ],
    );
  }
}

class _HintBar extends StatelessWidget {
  final bool locked;

  const _HintBar({required this.locked});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Icon(
            locked ? Icons.lock_outline_rounded : Icons.touch_app_outlined,
            size: 15,
            color: Colors.white.withValues(alpha: 0.35),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              locked
                  ? 'Locked — dim area won\'t close. Tap lock to unlock, or power to exit.'
                  : 'Tap dimmed area outside the TV to close, or use power.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceBadge extends StatelessWidget {
  final bool isYoutube;

  const _SourceBadge({required this.isYoutube});

  @override
  Widget build(BuildContext context) {
    if (isYoutube) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(
            colors: [
              const Color(0xFFFF0000).withValues(alpha: 0.92),
              const Color(0xFFb30000).withValues(alpha: 0.9),
            ],
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.play_circle_filled_rounded,
              color: Colors.white,
              size: 16,
            ),
            SizedBox(width: 4),
            Text(
              'YT',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 11,
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: AppColors.primary2.withValues(alpha: 0.4),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.hd_rounded, color: AppColors.amber, size: 16),
          const SizedBox(width: 2),
          Text(
            'HD',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.95),
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
