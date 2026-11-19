import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/audio_books/quran_playback.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/channel_details/channel_details_controller.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/channel_details_hero.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/channel_episodes_header.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/channel_rss_loading_tile.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/comments_bottom_sheet.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';
import '../widgets/channel_info.dart';
import '../widgets/episode_item.dart';
import '../widgets/published_category_chips.dart';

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

  bool _playTransitionInFlight = false;
  String? _selectedEpisodeCategory;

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
    final visible = _visibleEpisodes(_controller.episodes);
    if (VideoOverlay.opensFor(latest)) {
      _playTransitionInFlight = true;
      HapticFeedback.lightImpact();
      VideoOverlay.show(
        context,
        latest,
        useTelevisionChrome: VideoOverlay.useTelevisionChromeFor(latest),
      );
      _endPlayTransitionSoon();
      return;
    }

    final queue = _playbackQueueFor(latest, visible);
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

  List<String> _episodeCategories(List<EpisodeModel> episodes) {
    final names = <String>{};
    for (final episode in episodes) {
      final name = episode.categoryName.trim();
      if (name.isNotEmpty) names.add(name);
    }
    final sorted = names.toList()..sort();
    return sorted;
  }

  List<EpisodeModel> _visibleEpisodes(List<EpisodeModel> episodes) {
    final listable = [
      for (final episode in episodes)
        if (episode.isListableEpisode) episode,
    ];
    final selected = _selectedEpisodeCategory;
    final visible = selected == null
        ? listable
        : [
            for (final episode in listable)
              if (episode.categoryName.trim() == selected) episode,
          ];
    if (visible.any(isQuranEpisode)) {
      final sorted = List<EpisodeModel>.from(visible)
        ..sort((a, b) {
          final left = quranSurahNumber(a) ?? 0;
          final right = quranSurahNumber(b) ?? 0;
          return left.compareTo(right);
        });
      return sorted;
    }
    return EpisodeModel.oldestFirst(visible);
  }

  List<EpisodeModel> _playbackQueueFor(
    EpisodeModel selected,
    List<EpisodeModel> visible,
  ) {
    final playable = visible.where(_controller.canStartPlayback).toList();
    if (playable.isEmpty) {
      return _controller.canStartPlayback(selected) ? [selected] : const [];
    }
    final index = playable.indexWhere((e) => e.uuid == selected.uuid);
    if (index <= 0) return playable;
    return [...playable.sublist(index), ...playable.sublist(0, index)];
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
            final categories = _episodeCategories(episodes);
            final visibleEpisodes = _visibleEpisodes(episodes);
            return CustomScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                ChannelDetailsHero(
                  series: widget.series,
                  topPadding: topPad,
                ),
                SliverToBoxAdapter(
                  child: ChannelInfo(
                    series: widget.series,
                    episodeCount: _controller.episodeCount,
                  ),
                ),
                if (categories.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 4),
                      child: PublishedCategoryChips(
                        categories: categories,
                        selectedCategory: _selectedEpisodeCategory,
                        onCategorySelected: (cat) {
                          setState(() => _selectedEpisodeCategory = cat);
                        },
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: ChannelEpisodesHeader(
                    episodeCount: _selectedEpisodeCategory == null
                        ? _controller.episodeCount
                        : visibleEpisodes.length,
                  ),
                ),
                if (visibleEpisodes.isEmpty && !_controller.showRssPlaceholder)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                      child: Text(
                        AppTexts.noEpsiodesYet,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: HomePageTheme.inkPrimary.withValues(
                            alpha: 0.55,
                          ),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final episode = visibleEpisodes[index];
                      return EpisodeItem(
                        ep: episode,
                        allEpisodes: visibleEpisodes,
                        onTap: () => _onEpisodeSelected(episode),
                        onLike: _onEpisodeLike,
                        onComment: _onEpisodeComment,
                      );
                    }, childCount: visibleEpisodes.length),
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
