import 'dart:async';
import 'dart:math' as math;

import 'package:chewie/chewie.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/routes/app_router.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/nav_shape.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/channel_details/channel_episode_mutations.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/channel_details/episode_interaction_cache.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/utils/published_listen_statics.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/comments_bottom_sheet.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../../../../../core/utils/enums.dart';

class VideoOverlay extends StatefulWidget {
  final EpisodeModel activeVideoEpisode;

  /// Retro TV frame. Defaults to [useTelevisionChromeFor] so only real YouTube
  /// URLs get the cabinet UI; plain MP4/HLS episodes use [televisionChrome] false.
  final bool useTelevisionChrome;

  /// Shrinks the player into a corner so the screen behind stays usable.
  final bool minimized;
  final VoidCallback? onMinimize;
  final VoidCallback? onExpand;
  final VoidCallback? onClose;

  VideoOverlay({
    super.key,
    required this.activeVideoEpisode,
    bool? useTelevisionChrome,
    this.minimized = false,
    this.onMinimize,
    this.onExpand,
    this.onClose,
  }) : useTelevisionChrome =
            useTelevisionChrome ?? useTelevisionChromeFor(activeVideoEpisode);

  /// True when [mediaUrl] is a YouTube watch / youtu.be link (TV UI only for these).
  static bool useTelevisionChromeFor(EpisodeModel ep) {
    final id = YoutubePlayer.convertUrlToId(ep.mediaUrl.trim());
    return id != null && id.isNotEmpty;
  }

  /// YouTube stays in the overlay. Uploaded video episodes play as audio
  /// in the mini player, same as favourites.
  static bool opensFor(EpisodeModel ep) {
    if (ep.mediaUrl.trim().isEmpty) return false;
    if (ep.contentType == ContentType.youtube) return true;
    final source = (ep.source ?? '').toLowerCase();
    if (source.contains('youtube')) return true;
    return useTelevisionChromeFor(ep);
  }

  static final ValueNotifier<EpisodeModel?> _episode = ValueNotifier(null);
  static bool? _chrome;
  static Completer<void>? _shown;

  static Future<void> show(
    BuildContext context,
    EpisodeModel episode, {
    bool? useTelevisionChrome,
  }) {
    if (!context.mounted) return Future.value();
    recordPublishedListenView(context, episode);
    final pending = _shown;
    if (pending != null && !pending.isCompleted) {
      pending.complete();
    }
    _chrome = useTelevisionChrome;
    _shown = Completer<void>();
    _episode.value = episode;
    return _shown!.future;
  }

  static void dismiss() {
    _episode.value = null;
    _chrome = null;
    suppressForSheet.value = false;
    backBlocked.value = false;
    final pending = _shown;
    _shown = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete();
    }
  }

  /// True while a fullscreen player should consume the system back button.
  static final ValueNotifier<bool> backBlocked = ValueNotifier(false);

  /// Hides the TV overlay (and lets taps through) so navigator sheets can show above.
  static final ValueNotifier<bool> suppressForSheet = ValueNotifier(false);

  static Future<bool> handleRootBack() async {
    if (suppressForSheet.value) return false;
    return _VideoOverlayState.handleRootBack();
  }

  @override
  State<VideoOverlay> createState() => _VideoOverlayState();
}

/// Sits above the navigator so a minimized player stays while switching tabs.
class VideoOverlayHost extends StatefulWidget {
  const VideoOverlayHost({super.key});

  @override
  State<VideoOverlayHost> createState() => _VideoOverlayHostState();
}

class _VideoOverlayHostState extends State<VideoOverlayHost> {
  late final OverlayEntry _entry = OverlayEntry(
    opaque: false,
    maintainState: true,
    builder: (context) => const _VideoOverlayLayer(),
  );

  @override
  Widget build(BuildContext context) {
    return Overlay(
      clipBehavior: Clip.none,
      initialEntries: [_entry],
    );
  }
}

class _VideoOverlayLayer extends StatelessWidget {
  const _VideoOverlayLayer();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: VideoOverlay.suppressForSheet,
      builder: (context, suppress, _) {
        return ValueListenableBuilder<EpisodeModel?>(
          valueListenable: VideoOverlay._episode,
          builder: (context, episode, _) {
            if (episode == null) {
              return const IgnorePointer(child: SizedBox.shrink());
            }
            // Stable tree so player State survives sheet suppress.
            return IgnorePointer(
              ignoring: suppress,
              child: Opacity(
                opacity: suppress ? 0 : 1,
                child: VideoOverlay(
                  key: ValueKey(episode.uuid),
                  activeVideoEpisode: episode,
                  useTelevisionChrome: VideoOverlay._chrome,
                  onClose: VideoOverlay.dismiss,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _VideoOverlayState extends State<VideoOverlay> {
  static _VideoOverlayState? _active;

  static Future<bool> handleRootBack() async {
    final state = _active;
    if (state == null || !state.mounted) return false;
    if (state._isMinimized) return false;
    if (state._locked) return true;
    state._minimize();
    return true;
  }

  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;
  YoutubePlayerController? _youtubeController;
  bool _isInitialized = false;
  bool _initFailed = false;
  bool _locked = false;
  bool _localMinimized = false;
  double? _pipLeft;
  double? _pipTop;
  Offset? _pipPointerStart;
  Offset? _pipPosAtPointerDown;
  bool _pipDidDrag = false;
  EpisodeModel? _interactionEpisode;

  EpisodeModel get _episode =>
      _interactionEpisode ?? widget.activeVideoEpisode;

  EpisodeModel _episodeWithFlags() {
    final episode = _episode;
    final publisherId = (episode.userId ?? '').trim();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (publisherId.isEmpty || uid == null) return episode;
    if (_interactionEpisode != null &&
        _interactionEpisode!.uuid == episode.uuid) {
      return _interactionEpisode!;
    }
    return EpisodeInteractionCache.instance.apply(episode, publisherId, uid);
  }

  BuildContext? get _navContext =>
      AppRouter.instance.navigatorKey.currentContext;

  void _togglePublishedLike() {
    final raw = widget.activeVideoEpisode;
    if (!showsPublishedSocialActions(raw)) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final publisherId = (raw.userId ?? '').trim();
    if (publisherId.isEmpty) return;

    final episode = _episodeWithFlags();
    final wasLiked = episode.isLiked;
    final updated = withLikeToggled(episode);
    HapticFeedback.lightImpact();
    setState(() => _interactionEpisode = updated);
    EpisodeInteractionCache.instance.write(updated, publisherId, uid);

    final root = _navContext;
    String username = 'User';
    if (root != null) {
      try {
        username =
            root.read<ProfileBloc>().state.userModel?.username ?? 'User';
      } catch (_) {}
      try {
        root.read<PublishBloc>().add(
          StaticsEvent(
            userId: publisherId,
            uuid: episode.uuid,
            field: wasLiked ? 'unlike' : 'like',
            username: username,
            userID: uid,
            episode: episode,
          ),
        );
      } catch (_) {}
    }
    Toasts.displayToast(wasLiked ? AppTexts.likeRemoved : AppTexts.likeSent);
  }

  Future<void> _openPublishedComments() async {
    final raw = widget.activeVideoEpisode;
    if (!showsPublishedSocialActions(raw)) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final publisherId = (raw.userId ?? '').trim();
    if (publisherId.isEmpty) return;

    final sheetContext = _navContext;
    if (sheetContext == null || !sheetContext.mounted) return;

    final episode = _episodeWithFlags();
    HapticFeedback.selectionClick();
    VideoOverlay.suppressForSheet.value = true;
    ReviewModel? result;
    try {
      result = await showModalBottomSheet<ReviewModel?>(
        context: sheetContext,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        useRootNavigator: true,
        builder: (ctx) => CommentsBottomSheet(
          uuid: episode.uuid,
          userId: publisherId,
          reviews: episode.reviews ?? const <ReviewModel>[],
          episode: episode,
          responderName: episode.podcastName.trim().isNotEmpty
              ? episode.podcastName.trim()
              : null,
        ),
      );
    } finally {
      VideoOverlay.suppressForSheet.value = false;
    }
    if (!mounted || result == null) return;
    final updated = withCommentResult(episode, result);
    setState(() => _interactionEpisode = updated);
    EpisodeInteractionCache.instance.write(updated, publisherId, uid);
  }

  bool _episodeUsesYoutubePlayer(EpisodeModel ep) {
    final id = YoutubePlayer.convertUrlToId(ep.mediaUrl.trim());
    return id != null && id.isNotEmpty;
  }

  @override
  void initState() {
    super.initState();
    _active = this;
    _initializePlayer();
    WidgetsBinding.instance.addPostFrameCallback((_) => _publishBackState());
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

  bool get _isMinimized =>
      widget.onMinimize != null ? widget.minimized : _localMinimized;

  void _publishBackState() {
    final blocked = mounted && !_isMinimized;
    if (VideoOverlay.backBlocked.value != blocked) {
      VideoOverlay.backBlocked.value = blocked;
    }
  }

  void _close() {
    if (widget.onClose != null) {
      widget.onClose!();
      return;
    }
    Navigator.maybeOf(context)?.maybePop();
  }

  void _minimize() {
    if (_locked) return;
    widget.onMinimize?.call();
    if (widget.onMinimize == null && mounted) {
      setState(() {
        _localMinimized = true;
        _locked = false;
      });
    }
    _publishBackState();
  }

  void _expand() {
    widget.onExpand?.call();
    if (widget.onExpand == null && mounted) {
      setState(() => _localMinimized = false);
    }
    _publishBackState();
  }

  Widget _buildPlainFullscreen(
    BuildContext context,
    double maxPlayerH,
    bool isYoutube,
    Widget player,
  ) {
    final ep = widget.activeVideoEpisode;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _locked) return;
        _minimize();
      },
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
                      showSocial: showsPublishedSocialActions(ep),
                      isLiked: _episodeWithFlags().isLiked,
                      onLike: _togglePublishedLike,
                      onComment: _openPublishedComments,
                      onToggleLock: () => setState(() => _locked = !_locked),
                      onMinimize: _minimize,
                      onClose: _close,
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 960),
                          child: player,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                    child: Text(
                      _locked
                          ? 'Locked — tap lock to unlock or power to exit.'
                          : 'Minimize to keep watching, or tap dimmed area to close.',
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
    if (_active == this) {
      _active = null;
      VideoOverlay.backBlocked.value = false;
    }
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

    if (_isMinimized) {
      return _buildMinimized(context, isYoutube);
    }
    return _buildFullscreen(context, ep, isYoutube, screen, maxPlayerH);
  }

  Widget _buildFullscreen(
    BuildContext context,
    EpisodeModel ep,
    bool isYoutube,
    Size screen,
    double maxPlayerH,
  ) {
    if (!widget.useTelevisionChrome) {
      return _buildPlainFullscreen(
        context,
        maxPlayerH,
        isYoutube,
        _buildScreenContent(
          context,
          math.max(maxPlayerH, screen.height * 0.72),
          isYoutube,
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _locked) return;
        _minimize();
      },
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
                          showSocial: showsPublishedSocialActions(ep),
                          isLiked: _episodeWithFlags().isLiked,
                          onLike: _togglePublishedLike,
                          onComment: _openPublishedComments,
                          onToggleLock: () =>
                              setState(() => _locked = !_locked),
                          onMinimize: _minimize,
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

  static const _pipDragSlop = 8.0;

  Offset _clampPipOffset(
    Offset offset, {
    required Size screen,
    required EdgeInsets padding,
    required double width,
    required double height,
  }) {
    const margin = 12.0;
    final navClearance = ListenerBottomNavBar.clearance(padding.bottom);
    final minLeft = padding.left + margin;
    final maxLeft = math.max(minLeft, screen.width - width - padding.right - margin);
    final minTop = padding.top + margin;
    final maxTop = math.max(minTop, screen.height - height - navClearance);
    return Offset(
      offset.dx.clamp(minLeft, maxLeft),
      offset.dy.clamp(minTop, maxTop),
    );
  }

  Widget _buildMinimized(BuildContext context, bool isYoutube) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    final padding = media.padding;
    final width = (screen.width * 0.46).clamp(196.0, 280.0);
    const headerHeight = 44.0;
    final playerHeight = width * 9 / 16;
    final height = headerHeight + playerHeight;
    final defaultOffset = _clampPipOffset(
      Offset(screen.width, screen.height),
      screen: screen,
      padding: padding,
      width: width,
      height: height,
    );
    final pos = _clampPipOffset(
      Offset(_pipLeft ?? defaultOffset.dx, _pipTop ?? defaultOffset.dy),
      screen: screen,
      padding: padding,
      width: width,
      height: height,
    );
    final ep = widget.activeVideoEpisode;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: pos.dx,
          top: pos.dy,
          width: width,
          child: Material(
            color: const Color(0xFF111318),
            elevation: 16,
            shadowColor: Colors.black.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: headerHeight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 2, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Listener(
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: (event) {
                              _pipPointerStart = event.position;
                              _pipPosAtPointerDown = pos;
                              _pipDidDrag = false;
                            },
                            onPointerMove: (event) {
                              final start = _pipPointerStart;
                              if (start == null) return;
                              final delta = event.position - start;
                              if (!_pipDidDrag &&
                                  delta.distance < _pipDragSlop) {
                                return;
                              }
                              _pipDidDrag = true;
                              final next = _clampPipOffset(
                                (_pipPosAtPointerDown ?? defaultOffset) +
                                    delta,
                                screen: screen,
                                padding: padding,
                                width: width,
                                height: height,
                              );
                              setState(() {
                                _pipLeft = next.dx;
                                _pipTop = next.dy;
                              });
                            },
                            onPointerUp: (_) {
                              _pipPointerStart = null;
                              _pipPosAtPointerDown = null;
                              _pipDidDrag = false;
                            },
                            onPointerCancel: (_) {
                              _pipPointerStart = null;
                              _pipPosAtPointerDown = null;
                              _pipDidDrag = false;
                            },
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.drag_indicator_rounded,
                                  color: Colors.white38,
                                  size: 18,
                                ),
                                Icon(
                                  isYoutube
                                      ? Icons.play_circle_filled_rounded
                                      : Icons.hd_rounded,
                                  color: isYoutube
                                      ? const Color(0xFFFF4444)
                                      : AppColors.amber,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    ep.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: AppTexts.videoPlayerExpand,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          onPressed: _expand,
                          icon: const Icon(
                            Icons.open_in_full_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ),
                        IconButton(
                          tooltip: AppTexts.close,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          onPressed: _close,
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _buildScreenContent(
                  context,
                  playerHeight,
                  isYoutube,
                  compact: true,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScreenContent(
    BuildContext context,
    double maxPlayerH,
    bool isYoutube, {
    bool compact = false,
  }) {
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
              child: YoutubePlayer(
                controller: _youtubeController!,
                showVideoProgressIndicator: true,
                progressIndicatorColor: AppColors.amber,
                progressColors: ProgressBarColors(
                  playedColor: AppColors.amber,
                  handleColor: AppColors.amberTwo,
                  bufferedColor: Colors.white.withValues(alpha: 0.35),
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                ),
                topActions: const [SizedBox(width: 8)],
                bottomActions: compact
                    ? [
                        const SizedBox(width: 6),
                        ProgressBar(
                          isExpanded: true,
                          colors: ProgressBarColors(
                            playedColor: AppColors.amber,
                            handleColor: AppColors.amberTwo,
                            bufferedColor: Colors.white.withValues(alpha: 0.35),
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ]
                    : [
                        const SizedBox(width: 14),
                        const CurrentPosition(),
                        const SizedBox(width: 8),
                        ProgressBar(
                          isExpanded: true,
                          colors: ProgressBarColors(
                            playedColor: AppColors.amber,
                            handleColor: AppColors.amberTwo,
                            bufferedColor: Colors.white.withValues(alpha: 0.35),
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.12,
                            ),
                          ),
                        ),
                        const RemainingDuration(),
                        const PlaybackSpeedButton(),
                      ],
              ),
            )
          : AspectRatio(
              aspectRatio: _chewieController!.aspectRatio ?? (16 / 9),
              child: compact
                  ? GestureDetector(
                      onTap: () {
                        final player = _videoPlayerController;
                        if (player == null) return;
                        if (player.value.isPlaying) {
                          player.pause();
                        } else {
                          player.play();
                        }
                      },
                      child: VideoPlayer(_videoPlayerController!),
                    )
                  : Chewie(controller: _chewieController!),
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
  final bool showSocial;
  final bool isLiked;
  final VoidCallback? onLike;
  final VoidCallback? onComment;
  final VoidCallback onToggleLock;
  final VoidCallback onMinimize;
  final VoidCallback onClose;

  const _TopControlBar({
    required this.episode,
    required this.isYoutube,
    required this.locked,
    this.showSocial = false,
    this.isLiked = false,
    this.onLike,
    this.onComment,
    required this.onToggleLock,
    required this.onMinimize,
    required this.onClose,
  });

  Widget _chromeButton({
    required VoidCallback? onTap,
    required IconData icon,
    required Color iconColor,
    Color? fill,
    Color? border,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: fill ?? Colors.white.withValues(alpha: 0.08),
            border: Border.all(
              color: border ?? Colors.white.withValues(alpha: 0.12),
            ),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
      ),
    );
  }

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
          const SizedBox(width: 6),
          if (showSocial) ...[
            Tooltip(
              message: AppTexts.like,
              child: _chromeButton(
                onTap: locked ? null : onLike,
                icon: isLiked
                    ? Icons.thumb_up_rounded
                    : Icons.thumb_up_outlined,
                iconColor: locked
                    ? Colors.white38
                    : (isLiked ? AppColors.amber : Colors.white70),
                fill: isLiked && !locked
                    ? AppColors.amber.withValues(alpha: 0.18)
                    : null,
                border: isLiked && !locked
                    ? AppColors.amber.withValues(alpha: 0.45)
                    : null,
              ),
            ),
            const SizedBox(width: 6),
            Tooltip(
              message: AppTexts.comments,
              child: _chromeButton(
                onTap: locked ? null : onComment,
                icon: Icons.mode_comment_outlined,
                iconColor: locked ? Colors.white38 : Colors.white70,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Tooltip(
            message: AppTexts.videoPlayerMinimize,
            child: _chromeButton(
              onTap: locked ? null : onMinimize,
              icon: Icons.picture_in_picture_alt_rounded,
              iconColor: locked ? Colors.white38 : Colors.white70,
            ),
          ),
          const SizedBox(width: 6),
          Tooltip(
            message: locked
                ? 'Unlock — tap dimmed area outside to close'
                : 'Lock — ignore taps outside; use ✕ to close',
            child: _chromeButton(
              onTap: onToggleLock,
              icon: locked ? Icons.lock_rounded : Icons.lock_open_rounded,
              iconColor: locked ? AppColors.amber : Colors.white70,
              fill: locked
                  ? AppColors.amber.withValues(alpha: 0.22)
                  : Colors.white.withValues(alpha: 0.08),
              border: locked
                  ? AppColors.amber.withValues(alpha: 0.55)
                  : Colors.white.withValues(alpha: 0.12),
            ),
          ),
          const SizedBox(width: 6),
          _chromeButton(
            onTap: onClose,
            icon: Icons.power_settings_new_rounded,
            iconColor: Colors.white,
            fill: AppColors.redBlood.withValues(alpha: 0.2),
            border: AppColors.redBlood.withValues(alpha: 0.45),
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
                  : 'Minimize to keep watching while you browse, or tap outside to close.',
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
