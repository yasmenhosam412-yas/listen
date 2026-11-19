import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/widgets/coach_reflection_sheet.dart';
import 'package:liste/core/global/audio_handler.dart';
import 'package:liste/core/global/playback_speed_cubit.dart';
import 'package:liste/core/global/sleep_timer_cubit.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/utils/system_volume.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/confetti_celebration.dart';
import 'package:liste/core/widgets/nav_shape.dart';
import 'package:liste/core/widgets/sleep_timer_sheet.dart';
import 'package:liste/main.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/widgets/offline_download_button.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/channel_details/channel_episode_mutations.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/channel_details/episode_interaction_cache.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/utils/published_listen_statics.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/comments_bottom_sheet.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'package:liste/screens/listener_flow/share/episode_share_card.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/expanded_player.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/player_premium_sheet.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/player_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';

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
  final Map<String, EpisodeModel> _publishedInteractionByUuid = {};

  bool get isRTL => Directionality.of(context) == TextDirection.rtl;

  @override
  void initState() {
    super.initState();
    _playbackSub = audioHandler.playbackState.listen(_onPlaybackStateChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final fav = context.read<FavBloc>();
      if (fav.state.requestState == RequestState.initial) {
        fav.add(GetAllFav());
      }
    });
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
                              padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                              child: Column(
                                children: [
                                  _mainRow(
                                    context,
                                    currentMediaItem,
                                    playing,
                                    isLoading,
                                  ),
                                  const SizedBox(height: 4),
                                  _toolsRow(context, currentMediaItem),
                                  const Spacer(),
                                  _transportRow(
                                    isLoading,
                                    playing,
                                    currentMediaItem,
                                  ),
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
      VideoOverlay.show(
        context,
        activeEpisode,
        useTelevisionChrome: VideoOverlay.useTelevisionChromeFor(activeEpisode),
      );
      return;
    }
    _expandPlayer(context);
  }

  Future<void> _seekBy(Duration delta) async {
    HapticFeedback.selectionClick();
    final pos = audioHandler.player.position;
    final total = audioHandler.player.duration ?? Duration.zero;
    var next = pos + delta;
    if (next < Duration.zero) next = Duration.zero;
    if (total > Duration.zero && next > total) next = total;
    await audioHandler.seek(next);
  }

  void _cycleSpeed() {
    final cubit = context.read<PlaybackSpeedCubit>();
    final premium = context.read<PremiumCubit>().unlocksNonCore;
    final options = <double>[
      ...PlaybackSpeedCubit.freePresets,
      if (premium) ...PlaybackSpeedCubit.premiumPresets,
    ]..sort();
    if (options.isEmpty) return;
    final current = cubit.state.speed;
    final index = options.indexOf(current);
    final next = options[(index + 1) % options.length];
    HapticFeedback.selectionClick();
    cubit.setSpeed(next);
  }

  void _toggleFavorite(EpisodeModel episode) {
    HapticFeedback.lightImpact();
    final fav = context.read<FavBloc>();
    final wasFav = fav.state.favListUUIDS.contains(episode.uuid);
    fav.add(
      ToggleFavEvent(episode: episode, podcastSerisec: widget.episodes),
    );
    Toasts.displayToast(wasFav ? AppTexts.removeFromFav : AppTexts.addToFav);
  }

  void _shareEpisode(EpisodeModel episode) {
    if (episode.uuid.isEmpty) return;
    HapticFeedback.selectionClick();
    showEpisodeShareCard(
      context: context,
      episode: episode,
      source: widget.source,
    );
  }

  EpisodeModel _episodeForPublishedInteractions(EpisodeModel episode) {
    final local = _publishedInteractionByUuid[episode.uuid];
    if (local != null) return local;
    final publisherId = (episode.userId ?? '').trim();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (publisherId.isEmpty || uid == null) return episode;
    return EpisodeInteractionCache.instance.apply(episode, publisherId, uid);
  }

  void _togglePublishedLike(EpisodeModel raw) {
    if (!showsPublishedSocialActions(raw)) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final publisherId = (raw.userId ?? '').trim();
    if (publisherId.isEmpty || raw.uuid.trim().isEmpty) return;

    final episode = _episodeForPublishedInteractions(raw);
    final wasLiked = episode.isLiked;
    final updated = withLikeToggled(episode);
    HapticFeedback.lightImpact();
    setState(() => _publishedInteractionByUuid[episode.uuid] = updated);
    EpisodeInteractionCache.instance.write(updated, publisherId, uid);

    String username = 'User';
    try {
      username =
          context.read<ProfileBloc>().state.userModel?.username ?? 'User';
    } catch (_) {}

    context.read<PublishBloc>().add(
      StaticsEvent(
        userId: publisherId,
        uuid: episode.uuid,
        field: wasLiked ? 'unlike' : 'like',
        username: username,
        userID: uid,
        episode: episode,
      ),
    );
    Toasts.displayToast(wasLiked ? AppTexts.likeRemoved : AppTexts.likeSent);
  }

  Future<void> _openPublishedComments(EpisodeModel raw) async {
    if (!showsPublishedSocialActions(raw)) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final publisherId = (raw.userId ?? '').trim();
    if (publisherId.isEmpty || raw.uuid.trim().isEmpty) return;

    final episode = _episodeForPublishedInteractions(raw);
    HapticFeedback.selectionClick();
    final result = await showModalBottomSheet<ReviewModel?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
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
    if (!mounted || result == null) return;
    final updated = withCommentResult(episode, result);
    setState(() => _publishedInteractionByUuid[episode.uuid] = updated);
    EpisodeInteractionCache.instance.write(updated, publisherId, uid);
  }

  Future<void> _stopAndHide() async {
    HapticFeedback.mediumImpact();
    await audioHandler.pause();
    widget.onHide?.call();
  }

  Widget _topProgress(MediaItem? currentMediaItem) {
    final contentTypeStr = currentMediaItem?.extras?['contentType'] as String?;
    final isYoutube = contentTypeStr == ContentType.youtube.name;
    if (isYoutube) {
      return const SizedBox(height: 10);
    }

    return StreamBuilder<Duration?>(
      stream: audioHandler.player.durationStream,
      initialData: audioHandler.player.duration,
      builder: (context, durationSnapshot) {
        final total = visiblePlaybackDuration(
          currentMediaItem,
          durationSnapshot.data,
        );
        return StreamBuilder<Duration>(
      stream: audioHandler.player.positionStream,
      initialData: audioHandler.player.position,
      builder: (context, posSnapshot) {
        final position = posSnapshot.data ?? audioHandler.player.position;

        if (total.inMilliseconds == 0) {
          return const SizedBox(height: 10);
        }

        if (!_isDragging) {
          _sliderValue = position.inMilliseconds / total.inMilliseconds;
        }

        final progress = _sliderValue.clamp(0.0, 1.0);
        return Directionality(
          textDirection: TextDirection.ltr,
          child: GestureDetector(
          onHorizontalDragStart: (_) => setState(() => _isDragging = true),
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
            height: 10,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const thumb = 10.0;
                  final trackWidth = constraints.maxWidth;
                  final fillWidth = trackWidth * progress;
                  final thumbLeft = (trackWidth - thumb) * progress;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Center(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.primary2.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          height: 4,
                          width: fillWidth,
                          margin: const EdgeInsets.symmetric(vertical: 3),
                          decoration: const BoxDecoration(
                            gradient: PlayerTheme.playGradient,
                            borderRadius: BorderRadius.horizontal(
                              left: Radius.circular(99),
                              right: Radius.circular(99),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: thumbLeft,
                        top: 0,
                        child: Container(
                          width: thumb,
                          height: thumb,
                          decoration: BoxDecoration(
                            color: AppColors.primary2,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x332172B3),
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        );
      },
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
    final mediaUuid =
        (currentMediaItem?.extras?['uuid'] as String?)?.trim() ?? '';
    final selectedUuid = widget.podcast.uuid.trim();
    final mediaMatchesSelected =
        mediaUuid.isNotEmpty && selectedUuid.isNotEmpty && mediaUuid == selectedUuid;
    // While audio is still catching up, prefer the episode the user just tapped.
    final displayEpisode = mediaMatchesSelected
        ? _resolveActiveEpisode(currentMediaItem)
        : widget.podcast;

    var rawArt = displayEpisode.imageUrl.trim();
    if (rawArt.isEmpty && mediaMatchesSelected) {
      rawArt = (currentMediaItem?.artUri?.toString() ?? '').trim();
    }
    final imageUrl = rawArt.isEmpty
        ? ''
        : NetworkImageUrlOptimizer.optimize(rawArt, NetworkImagePreset.thumb);

    String title = displayEpisode.title.replaceAll(
      RegExp(r'<[^>]*>|&[^;]+;'),
      ' ',
    );
    if (title.trim().isEmpty && mediaMatchesSelected) {
      title = (currentMediaItem?.title ?? '').replaceAll(
        RegExp(r'<[^>]*>|&[^;]+;'),
        ' ',
      );
    }

    final contentTypeStr = mediaMatchesSelected
        ? (currentMediaItem?.extras?['contentType'] as String?)
        : displayEpisode.contentType.name;
    final isYoutube = contentTypeStr == ContentType.youtube.name;
    final active = displayEpisode;
    final sourceLabel = [
      if (isYoutube) AppTexts.youtubeVideo,
      if ((active.source ?? widget.source).trim().isNotEmpty)
        (active.source ?? widget.source).trim(),
    ].join(' · ');
    final statusLabel = playing ? AppTexts.nowPlaying : AppTexts.paused;

    return InkWell(
      onTap: () => _openYoutubeOrExpand(context, currentMediaItem),
      borderRadius: BorderRadius.circular(14),
      child: Row(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: imageUrl.isEmpty
                    ? const ColoredBox(
                        color: Color(0xFFE8F0F8),
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: Icon(
                            Icons.graphic_eq_rounded,
                            color: AppColors.primary2,
                            size: 26,
                          ),
                        ),
                      )
                    : CachedNetworkImage(
                        imageUrl: imageUrl,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        memCacheWidth: 108,
                        memCacheHeight: 108,
                        placeholder: (_, __) => const ColoredBox(
                          color: Color(0xFFE8F0F8),
                          child: SizedBox(width: 52, height: 52),
                        ),
                        errorWidget: (_, __, ___) => const ColoredBox(
                          color: Color(0xFFE8F0F8),
                          child: SizedBox(
                            width: 52,
                            height: 52,
                            child: Icon(
                              Icons.graphic_eq_rounded,
                              color: AppColors.primary2,
                            ),
                          ),
                        ),
                      ),
              ),
              if (playing)
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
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
                const SizedBox(height: 4),
                Text(
                  sourceLabel.isEmpty ? statusLabel : '$statusLabel · $sourceLabel',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: playing ? AppColors.primary2 : PlayerTheme.inkMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          _playButton(isLoading, playing, currentMediaItem),
          IconButton(
            tooltip: AppTexts.nowPlaying,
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

  Widget _toolsRow(BuildContext context, MediaItem? currentMediaItem) {
    final episode = _resolveActiveEpisode(currentMediaItem);
    final published = showsPublishedSocialActions(episode);
    final publishedEpisode =
        published ? _episodeForPublishedInteractions(episode) : episode;
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          BlocBuilder<FavBloc, FavState>(
            builder: (context, state) {
              final isFav = state.favListUUIDS.contains(episode.uuid);
              return _toolIcon(
                tooltip: isFav ? AppTexts.removeFromFav : AppTexts.addToFav,
                icon: isFav
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: isFav ? AppColors.redBlood : PlayerTheme.inkMuted,
                onTap: () => _toggleFavorite(episode),
              );
            },
          ),
          if (published) ...[
            _toolIcon(
              tooltip: AppTexts.like,
              icon: publishedEpisode.isLiked
                  ? Icons.thumb_up_rounded
                  : Icons.thumb_up_outlined,
              color: publishedEpisode.isLiked
                  ? AppColors.primary2
                  : PlayerTheme.inkMuted,
              onTap: () => _togglePublishedLike(episode),
            ),
            _toolIcon(
              tooltip: AppTexts.comments,
              icon: Icons.mode_comment_outlined,
              onTap: () => _openPublishedComments(episode),
            ),
          ],
          _toolIcon(
            tooltip: AppTexts.share,
            icon: Icons.ios_share_rounded,
            onTap: () => _shareEpisode(episode),
          ),
          OfflineDownloadButton(episode: episode),
          _toolIcon(
            tooltip: AppTexts.coachWriteUnderstanding,
            icon: Icons.school_rounded,
            onTap: () => CoachReflectionSheet.open(
              context,
              episode: episode,
              episodeTitle: episode.title,
              sourceName: (episode.source ?? widget.source).trim(),
            ),
          ),
          _toolIcon(
            tooltip: AppTexts.premiumListeningTools,
            icon: Icons.high_quality_rounded,
            onTap: () => showPlayerPremiumSheet(
              context,
              episode: episode,
            ),
          ),
          _toolIcon(
            tooltip: AppTexts.premiumTitle,
            icon: Icons.workspace_premium_rounded,
            color: AppColors.amberTwo,
            onTap: () => PremiumAccess.openPaywall(context),
          ),
          BlocBuilder<PlaybackSpeedCubit, PlaybackSpeedState>(
            builder: (context, speedState) {
              final speed = speedState.speed;
              final label = speed == speed.roundToDouble()
                  ? '${speed.toInt()}x'
                  : '${speed}x';
              return _toolChip(
                tooltip: AppTexts.playbackSpeed,
                label: label,
                active: speed != 1.0,
                onTap: _cycleSpeed,
              );
            },
          ),
          BlocBuilder<SleepTimerCubit, SleepTimerState>(
            builder: (context, sleepState) {
              return _toolChip(
                tooltip: AppTexts.sleepTimerTitle,
                icon: Icons.nightlight_round,
                label: sleepState.isActive
                    ? formatSleepCountdown(sleepState.secondsRemaining ?? 0)
                    : null,
                active: sleepState.isActive,
                onTap: () => showSleepTimerSheet(context),
              );
            },
          ),
          _toolIcon(
            tooltip: AppTexts.paused,
            icon: Icons.stop_rounded,
            onTap: _stopAndHide,
          ),
        ],
      ),
    );
  }

  Widget _toolIcon({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
    Color? color,
  }) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      onPressed: onTap,
      icon: Icon(icon, size: 20, color: color ?? PlayerTheme.inkMuted),
    );
  }

  Widget _toolChip({
    required String tooltip,
    required VoidCallback onTap,
    String? label,
    IconData? icon,
    bool active = false,
  }) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 4),
      child: Material(
        color: active
            ? AppColors.primary2.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Tooltip(
            message: tooltip,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      size: 16,
                      color: active ? AppColors.primary2 : PlayerTheme.inkMuted,
                    ),
                    if (label != null) const SizedBox(width: 4),
                  ],
                  if (label != null)
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: active ? AppColors.primary2 : PlayerTheme.inkMuted,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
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
            () => _seekBy(const Duration(seconds: -5)),
            onLongPress: () => _seekBy(const Duration(seconds: -15)),
          ),
          StreamBuilder<Duration?>(
            stream: audioHandler.player.durationStream,
            initialData: audioHandler.player.duration,
            builder: (context, durationSnapshot) {
              final total = visiblePlaybackDuration(
                currentMediaItem,
                durationSnapshot.data,
              );
              return StreamBuilder<Duration>(
            stream: audioHandler.player.positionStream,
            initialData: audioHandler.player.position,
            builder: (context, posSnapshot) {
              final position = posSnapshot.data ?? audioHandler.player.position;
              final shown = _isDragging && total.inMilliseconds > 0
                  ? Duration(
                      milliseconds:
                          (_sliderValue.clamp(0.0, 1.0) *
                                  total.inMilliseconds)
                              .round(),
                    )
                  : position;
              final remaining = total > shown ? total - shown : Duration.zero;
              return Text(
                total.inMilliseconds == 0
                    ? _formatDuration(shown)
                    : '${_formatDuration(shown)}  -${_formatDuration(remaining)}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _isDragging
                      ? AppColors.primary2
                      : PlayerTheme.inkMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              );
            },
          );
            },
          ),
          _transportIcon(
            isRTL ? Icons.replay_5_rounded : Icons.forward_5_rounded,
            () => _seekBy(const Duration(seconds: 5)),
            onLongPress: () => _seekBy(const Duration(seconds: 15)),
          ),
          _transportIcon(
            isRTL ? Icons.skip_previous_rounded : Icons.skip_next_rounded,
            () => audioHandler.skipToNext(),
          ),
        ],
      ),
    );
  }

  Widget _transportIcon(
    IconData icon,
    VoidCallback onPressed, {
    VoidCallback? onLongPress,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        onLongPress: onLongPress,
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
