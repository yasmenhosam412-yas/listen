import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/channel_details/channel_details_controller.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/channel_details_hero.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/channel_episodes_header.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/channel_rss_loading_tile.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/comments_bottom_sheet.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';
import '../widgets/channel_info.dart';
import '../widgets/episode_item.dart';

class ChannelDetailsScreen extends StatefulWidget {
  final PodcastSeriesModel series;
  final Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  )
  onSelectNew;
  final String userId;

  const ChannelDetailsScreen({
    super.key,
    required this.series,
    required this.onSelectNew,
    required this.userId,
  });

  @override
  State<ChannelDetailsScreen> createState() => _ChannelDetailsScreenState();
}

class _ChannelDetailsScreenState extends State<ChannelDetailsScreen> {
  late final ChannelDetailsController _controller;
  final ScrollController _scrollController = ScrollController();

  /// Avoid double-taps starting duplicate loads / double pops.
  bool _playTransitionInFlight = false;

  @override
  void initState() {
    super.initState();
    _controller = ChannelDetailsController(
      series: widget.series,
      fallbackUserId: widget.userId,
    )..start();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.hydrateAll();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 400) {
      _controller.loadMoreFromBuffer();
    }
  }

  void _endPlayTransitionSoon() {
    Future<void>.delayed(const Duration(milliseconds: 320), () {
      if (mounted) _playTransitionInFlight = false;
    });
  }

  void _dispatchStatics({
    required EpisodeModel episode,
    required String field,
    required String uid,
    String? username,
  }) {
    context.read<PublishBloc>().add(
      StaticsEvent(
        userId: _controller.publisherId,
        uuid: episode.uuid,
        field: field,
        username: username,
        userID: uid,
        episode: episode,
      ),
    );
  }

  void _onEpisodeLike(EpisodeModel episode) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final username =
        context.read<ProfileBloc>().state.userModel?.username ?? 'User';
    _controller.toggleLike(episode);
    if (episode.isLiked) {
      _dispatchStatics(
        episode: episode,
        field: 'unlike',
        uid: uid,
        username: username,
      );
      Toasts.displayToast(AppTexts.likeRemoved);
    } else {
      _dispatchStatics(
        episode: episode,
        field: 'like',
        uid: uid,
        username: username,
      );
      Toasts.displayToast(AppTexts.likeSent);
    }
  }

  Future<void> _onEpisodeComment(EpisodeModel episode) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final result = await showModalBottomSheet<ReviewModel?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CommentsBottomSheet(
        uuid: episode.uuid,
        userId: _controller.publisherId,
        reviews: episode.reviews ?? const <ReviewModel>[],
        episode: episode,
        responderName: widget.series.name,
      ),
    );
    if (!mounted || result == null) return;
    _controller.applyComment(episode.uuid, result);
  }

  void _onEpisodeSelected(EpisodeModel episode) {
    if (_playTransitionInFlight) return;

    if (!_controller.canStartPlayback(episode)) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!episode.isViewed) {
      if (uid != null) {
        _dispatchStatics(episode: episode, field: 'view', uid: uid);
      }
      _controller.markViewed(episode);
    }

    final latestRaw = _controller.episodeByUuid(episode.uuid) ?? episode;
    final latest = latestRaw.copyWith(
      source: latestRaw.contentType == ContentType.rss ? 'RSS' : 'Published',
    );
    final shouldOpenVideoOverlay =
        (latest.contentType == ContentType.youtube ||
            latest.contentType == ContentType.video) &&
        latest.mediaUrl.trim().isNotEmpty;
    if (shouldOpenVideoOverlay) {
      _playTransitionInFlight = true;
      HapticFeedback.lightImpact();
      showDialog<void>(
        context: context,
        builder: (dialogContext) => VideoOverlay(
          activeVideoEpisode: latest,
          useTelevisionChrome: VideoOverlay.useTelevisionChromeFor(latest),
        ),
      ).whenComplete(() {
        if (mounted) _playTransitionInFlight = false;
      });
      return;
    }

    final queue = _controller.playbackQueue(latest);
    if (queue.isEmpty) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }

    _playTransitionInFlight = true;
    HapticFeedback.lightImpact();
    widget.onSelectNew(latest, Duration.zero, queue);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _playTransitionInFlight = false;
        return;
      }
      Navigator.of(context).pop();
      _endPlayTransitionSoon();
    });
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;

    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        body: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final episodes = _controller.episodes;
            return CustomScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                ChannelDetailsHero(series: widget.series, topPadding: topPad),
                SliverToBoxAdapter(
                  child: ChannelInfo(
                    series: widget.series,
                    episodeCount: episodes.length,
                  ),
                ),
                SliverToBoxAdapter(
                  child: ChannelEpisodesHeader(episodeCount: episodes.length),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final episode = episodes[index];
                      return EpisodeItem(
                        ep: episode,
                        allEpisodes: episodes,
                        onTap: () => _onEpisodeSelected(episode),
                        onLike: _onEpisodeLike,
                        onComment: _onEpisodeComment,
                      );
                    }, childCount: episodes.length),
                  ),
                ),
                if (_controller.showRssPlaceholder)
                  const SliverToBoxAdapter(child: ChannelRssLoadingTile()),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: MediaQuery.paddingOf(context).bottom + 20,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
