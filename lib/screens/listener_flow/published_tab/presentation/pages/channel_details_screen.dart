import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../widgets/episode_item.dart';
import '../widgets/comments_bottom_sheet.dart';
import '../widgets/video_overlay.dart';
import '../widgets/channel_info.dart';
import '../widgets/sliver_app_bar_delegate.dart';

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

class _ChannelDetailsScreenState extends State<ChannelDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool showMiniPlayer = false;
  EpisodeModel? currentPodcast;
  List<EpisodeModel> currentPodcastEpisodes = [];

  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;
  YoutubePlayerController? _youtubeController;
  bool _isVideoPlaying = false;
  EpisodeModel? _activeVideoEpisode;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _listenToAudioHandler();
  }

  @override
  void dispose() {
    _videoPlayerController?.dispose();
    _chewieController?.dispose();
    _youtubeController?.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _listenToAudioHandler() {
    final mediaItem = audioHandler.mediaItem.value;
    if (mediaItem != null) {
      final uuid = mediaItem.extras?['uuid'];
      final ep = widget.series.episodes.cast<EpisodeModel?>().firstWhere(
        (e) => e?.uuid == uuid,
        orElse: () => null,
      );
      if (ep != null) {
        setState(() {
          currentPodcast = ep;
          currentPodcastEpisodes = widget.series.episodes;
          showMiniPlayer = true;
        });
      }
    }
  }

  void _togglePlayback() async {
    final playing = audioHandler.playbackState.value.playing;
    if (playing) {
      await audioHandler.pause();
    } else {
      await audioHandler.play();
    }
  }

  Future<void> _playVideo(EpisodeModel episode) async {
    await audioHandler.stop();
    setState(() {
      showMiniPlayer = false;
      _isVideoPlaying = true;
      _activeVideoEpisode = episode;
    });

    _videoPlayerController?.dispose();
    _chewieController?.dispose();
    _youtubeController?.dispose();

    if (episode.contentType == ContentType.youtube) {
      final videoId = YoutubePlayer.convertUrlToId(episode.mediaUrl);
      if (videoId != null) {
        _youtubeController = YoutubePlayerController(
          initialVideoId: videoId,
          flags: const YoutubePlayerFlags(autoPlay: true, mute: false),
        );
      } else {
        Toasts.displayToast("Invalid YouTube link");
        _closeVideo();
        return;
      }
    } else {
      _videoPlayerController = VideoPlayerController.networkUrl(
        Uri.parse(episode.mediaUrl),
      );

      await _videoPlayerController!.initialize();

      _chewieController = ChewieController(
        videoPlayerController: _videoPlayerController!,
        autoPlay: true,
        looping: false,
        aspectRatio: _videoPlayerController!.value.aspectRatio,
        materialProgressColors: ChewieProgressColors(
          playedColor: AppColors.primary2,
          handleColor: AppColors.primary2,
          backgroundColor: Colors.grey,
          bufferedColor: Colors.white.withOpacity(0.3),
        ),
        placeholder: Container(color: Colors.black),
        autoInitialize: true,
      );
    }

    setState(() {});

    if (mounted) {
      context.read<PublishBloc>().add(
        StaticsEvent(
          userId: episode.userId ?? "",
          uuid: episode.uuid,
          field: "viewers",
        ),
      );
    }
  }

  void _closeVideo() {
    _videoPlayerController?.pause();
    _youtubeController?.pause();
    setState(() {
      _isVideoPlaying = false;
      _activeVideoEpisode = null;
    });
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
              SliverPersistentHeader(
                pinned: true,
                delegate: SliverAppBarDelegate(
                  TabBar(
                    controller: _tabController,
                    labelColor: AppColors.primary2,
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: AppColors.primary2,
                    indicatorWeight: 3,
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                    tabs: const [
                      Tab(text: "All"),
                      Tab(text: "Audio"),
                      Tab(text: "Video & YT"),
                    ],
                  ),
                ),
              ),
              SliverFillRemaining(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildEpisodesList(widget.series.episodes),
                    _buildEpisodesList(
                      widget.series.episodes
                          .where((e) => e.contentType == ContentType.audio)
                          .toList(),
                    ),
                    _buildEpisodesList(
                      widget.series.episodes
                          .where(
                            (e) =>
                                e.contentType == ContentType.video ||
                                e.contentType == ContentType.youtube,
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_isVideoPlaying)
            VideoOverlay(
              activeVideoEpisode: _activeVideoEpisode,
              youtubeController: _youtubeController,
              chewieController: _chewieController,
              onClose: _closeVideo,
              onLike: () {
                if (_activeVideoEpisode != null) {
                  context.read<PublishBloc>().add(
                    StaticsEvent(
                      userId: _activeVideoEpisode!.userId ?? "",
                      uuid: _activeVideoEpisode!.uuid,
                      field: "likes",
                    ),
                  );
                  Toasts.displayToast("Liked video!");
                }
              },
              onComment: () {
                if (_activeVideoEpisode != null) {
                  _showCommentsSheet(
                    _activeVideoEpisode!.uuid,
                    _activeVideoEpisode!.userId ?? "",
                    _activeVideoEpisode?.reviews ?? [],
                  );
                }
              },
            ),
          if (showMiniPlayer && currentPodcast != null && !_isVideoPlaying)
            MiniPlayer(
              podcast: currentPodcast!,
              togglePlayback: _togglePlayback,
              bottomPadding: -85,
              height: 160,
              onHide: () => setState(() => showMiniPlayer = false),
              episodes: currentPodcastEpisodes,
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
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: CircleAvatar(
          backgroundColor: Colors.black26,
          child: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 18,
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: widget.series.uuid,
              child: Image.network(
                widget.series.imageUrl,
                fit: BoxFit.cover,
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.9),
                  ],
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
      builder: (context) => CommentsBottomSheet(
        uuid: uuid,
        userId: userId,
        reviews: reviews,
      ),
    );
  }

  Widget _buildEpisodesList(List<EpisodeModel> episodes) {
    if (episodes.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.layers_clear_outlined,
                size: 64,
                color: Colors.grey.shade300,
              ),
              const SizedBox(height: 16),
              const Text(
                "No elements found in this category",
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 200),
      itemCount: episodes.length,
      itemBuilder: (context, index) {
        final ep = episodes[index];
        return EpisodeItem(
          ep: ep,
          allEpisodes: widget.series.episodes,
          onTap: () {
            if (ep.contentType == ContentType.video ||
                ep.contentType == ContentType.youtube) {
              _playVideo(ep);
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
          onComment: (e) => _showCommentsSheet(e.uuid, e.userId ?? "", e.reviews ?? []),
          onMiniPlayer: (e) => _onEpisodeSelected(e),
        );
      },
    );
  }

  Future<void> _onEpisodeSelected(EpisodeModel podcast) async {
    _closeVideo();
    final progress = await PodcastProgressStore().getProgress(podcast.uuid);

    setState(() {
      currentPodcast = podcast;
      currentPodcastEpisodes = widget.series.episodes;
      showMiniPlayer = true;
      _isVideoPlaying = false;
    });

    await audioHandler.updateMediaItem(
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
    );

    audioHandler.play();
    widget.onSelectNew(
      podcast,
      progress ?? Duration.zero,
      widget.series.episodes,
    );

    context.read<PublishBloc>().add(
      StaticsEvent(
        userId: podcast.userId ?? "",
        uuid: podcast.uuid,
        field: "viewers",
      ),
    );
  }
}
