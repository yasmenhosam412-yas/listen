import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/main.dart';
import 'package:audio_service/audio_service.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/widgets/mini_player.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';
import '../../../../../core/utils/enums.dart';
import '../widgets/channel_info.dart';
import '../widgets/comments_bottom_sheet.dart';
import '../widgets/episode_item.dart';
import '../widgets/video_overlay.dart';

class ChannelDetailsScreen extends StatefulWidget {
  final PodcastSeriesModel series;
  final Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  )
  onSelectNew;

  const ChannelDetailsScreen({
    super.key,
    required this.series,
    required this.onSelectNew,
  });

  @override
  State<ChannelDetailsScreen> createState() => _ChannelDetailsScreenState();
}

class _ChannelDetailsScreenState extends State<ChannelDetailsScreen> {
  bool showMiniPlayer = false;
  EpisodeModel? currentPodcast;
  List<EpisodeModel> currentPodcastEpisodes = [];

  List<EpisodeModel> _allEpisodes = [];
  bool _isLoadingRss = false;

  @override
  void initState() {
    super.initState();
    _allEpisodes = List.from(widget.series.episodes);
    _listenToAudioHandler();
    _checkAndFetchRss();
  }

  Future<void> _checkAndFetchRss() async {
    final rssEpisodes = widget.series.episodes
        .where((e) => e.contentType == ContentType.rss)
        .toList();

    if (rssEpisodes.isNotEmpty) {
      setState(() => _isLoadingRss = true);

      try {
        List<EpisodeModel> fetchedItems = [];

        for (var rssEp in rssEpisodes) {
          final items = await RssParser.parseRss(
            rssEp.mediaUrl,
            userId: rssEp.userId,
          );

          if (items.isNotEmpty) {
            fetchedItems.addAll(items);
            _allEpisodes.removeWhere((e) => e.uuid == rssEp.uuid);
          }
        }

        if (fetchedItems.isNotEmpty) {
          setState(() {
            _allEpisodes.addAll(fetchedItems);
          });
        }
      } catch (e) {
        debugPrint("Error fetching RSS: $e");
      } finally {
        if (mounted) {
          setState(() => _isLoadingRss = false);
        }
      }
    }
  }

  void _listenToAudioHandler() {
    final mediaItem = audioHandler.mediaItem.value;

    if (mediaItem != null) {
      final uuid = mediaItem.extras?['uuid'];

      final ep = _allEpisodes.cast<EpisodeModel?>().firstWhere(
        (e) => e?.uuid == uuid,
        orElse: () => null,
      );

      if (ep != null) {
        setState(() {
          currentPodcast = ep;
          currentPodcastEpisodes = _allEpisodes;
          showMiniPlayer = true;
        });
      }
    }
  }

  void _onEpisodeSelected(EpisodeModel podcast) async {
    final progress = await PodcastProgressStore().getProgress(podcast.uuid);

    setState(() {
      currentPodcast = podcast;
      currentPodcastEpisodes = _allEpisodes;
      showMiniPlayer = true;
    });

    unawaited(
      audioHandler.updateMediaItem(
        MediaItem(
          id: podcast.mediaUrl,
          title: podcast.title,
          artUri: Uri.parse(podcast.imageUrl),
          displayDescription: podcast.description,
          extras: {
            'uuid': podcast.uuid,
            'userId': podcast.userId,
            'progress': progress?.inSeconds ?? 0,
            'contentType': podcast.contentType.name,
          },
        ),
      ),
    );

    widget.onSelectNew(podcast, progress ?? Duration.zero, _allEpisodes);

    if (!mounted) return;

    context.read<PublishBloc>().add(
      StaticsEvent(
        userId: podcast.userId ?? "",
        uuid: podcast.uuid,
        field: "viewers",
      ),
    );
  }

  void _showVideoOverlay(EpisodeModel episode) {
    showDialog(
      context: context,
      builder: (context) => VideoOverlay(activeVideoEpisode: episode),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              _buildAppBar(),

              SliverToBoxAdapter(child: ChannelInfo(series: widget.series)),

              if (_isLoadingRss)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary2,
                      ),
                    ),
                  ),
                ),

              SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final ep = _allEpisodes[index];

                  return EpisodeItem(
                    ep: ep,
                    allEpisodes: _allEpisodes,
                    onTap: () {
                      if (ep.contentType == ContentType.rss) {
                        Toasts.displayToast("Loading RSS feed...");
                        _checkAndFetchRss();
                      } else if (ep.contentType == ContentType.youtube) {
                        _showVideoOverlay(ep);
                      } else {
                        _onEpisodeSelected(ep);
                      }
                    },
                    onLike: (e) {
                      context.read<PublishBloc>().add(
                        StaticsEvent(
                          userId: e.userId ?? "",
                          uuid: e.uuid,
                          field: "likes",
                        ),
                      );
                      Toasts.displayToast("Liked!");
                    },
                    onComment: (e) => _showCommentsSheet(
                      e.uuid,
                      e.userId ?? "",
                      e.reviews ?? [],
                    ),
                    onMiniPlayer: (e) => _onEpisodeSelected(e),
                    onYoutubeLink: (e) {
                      _showVideoOverlay(e);
                    },
                  );
                }, childCount: _allEpisodes.length),
              ),
            ],
          ),

          if (showMiniPlayer && currentPodcast != null)
            MiniPlayer(
              podcast: currentPodcast!,
              togglePlayback: _togglePlayback,
              bottomPadding: -85,
              height: 160,
              onHide: () => setState(() => showMiniPlayer = false),
              episodes: currentPodcastEpisodes,
              source: 'Published',
            ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      elevation: 0,
      backgroundColor: AppColors.primary2,
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: widget.series.uuid,
              child: Image.network(widget.series.imageUrl, fit: BoxFit.cover),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.9)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCommentsSheet(
    String uuid,
    String userId,
    List<ReviewModel> reviews,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) {
        return CommentsBottomSheet(
          uuid: uuid,
          userId: userId,
          reviews: reviews,
        );
      },
    );
  }

  void _togglePlayback() async {
    final playing = audioHandler.playbackState.value.playing;

    if (playing) {
      await audioHandler.pause();
    } else {
      await audioHandler.play();
    }
  }
}
