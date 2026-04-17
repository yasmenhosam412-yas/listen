import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/main.dart';
import 'package:audio_service/audio_service.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/widgets/mini_player.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import '../../../../../core/utils/enums.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import '../../../user_fav_tab/presentation/controller/fav_state.dart';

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
  bool isSubscribed = false;
  bool isLiked = false;

  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;
  bool _isVideoPlaying = false;
  EpisodeModel? _activeVideoEpisode;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _listenToAudioHandler();
    _checkSubscriptionStatus();
  }

  void _checkSubscriptionStatus() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final doc = await FirebaseFirestore.instance
          .collection("users")
          .doc(uid)
          .collection("subscriptions")
          .doc(widget.series.uuid)
          .get();
      if (mounted) {
        setState(() {
          isSubscribed = doc.exists;
        });
      }
    }
  }

  @override
  void dispose() {
    _videoPlayerController?.dispose();
    _chewieController?.dispose();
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
    setState(() {
      _isVideoPlaying = false;
      _activeVideoEpisode = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              _buildAppBar(),
              SliverToBoxAdapter(child: _buildChannelInfo()),
              SliverPersistentHeader(
                pinned: true,
                delegate: _SliverAppBarDelegate(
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
                      Tab(text: "Video"),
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
                          .where((e) => e.contentType == ContentType.video)
                          .toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_isVideoPlaying && _chewieController != null)
            _buildVideoOverlay(),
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

  Widget _buildVideoOverlay() {
    return Container(
      color: Colors.black,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: _closeVideo,
                  ),
                  Expanded(
                    child: Text(
                      _activeVideoEpisode?.title ?? "Video Player",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Chewie(controller: _chewieController!),
              ),
            ),
            _buildVideoActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoActions() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildActionItem(
            Icons.favorite_rounded,
            "Like",
            color: Colors.white,
            onTap: () {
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
          ),
          _buildActionItem(
            Icons.comment_rounded,
            "Comment",
            color: Colors.white,
            onTap: () {
               if (_activeVideoEpisode != null) {
                  _showCommentsSheet(_activeVideoEpisode!.uuid, _activeVideoEpisode!.userId ?? "");
               }
            },
          ),
          _buildActionItem(
            Icons.share_rounded,
            "Share",
            color: Colors.white,
            onTap: () => Toasts.displayToast("Sharing..."),
          ),
        ],
      ),
    );
  }

  Widget _buildActionItem(IconData icon, String label, {required Color color, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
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
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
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
              child: CachedNetworkImage(
                imageUrl: widget.series.imageUrl,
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

  Widget _buildChannelInfo() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.series.name,
                      style: AppTextStyles.font16Black.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${widget.series.genres.join(' • ')}",
                      style: TextStyle(
                        color: AppColors.primary2.withOpacity(0.8),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _buildRatingBadge(),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            widget.series.description,
            style: TextStyle(
              color: Colors.grey.shade700,
              height: 1.5,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          _buildChannelActions(),
        ],
      ),
    );
  }

  Widget _buildRatingBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.amber.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
          const SizedBox(width: 4),
          Text(
            widget.series.avgRating.toStringAsFixed(1),
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildChannelActions() {
    return Row(
      children: [
        Expanded(
          child: _buildMainActionButton(
            isSubscribed ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
            isSubscribed ? "Subscribed" : "Subscribe",
            isPrimary: !isSubscribed,
            onTap: () async {
              final uid = FirebaseAuth.instance.currentUser?.uid;
              if (uid == null) {
                Toasts.displayToast("Please login first");
                return;
              }

              final topic = "podcast_${widget.series.uuid}";
              final subscriptionRef = FirebaseFirestore.instance
                  .collection("users")
                  .doc(uid)
                  .collection("subscriptions")
                  .doc(widget.series.uuid);

              try {
                if (isSubscribed) {
                  await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
                  await subscriptionRef.delete();
                  Toasts.displayToast("Unsubscribed from notifications");
                } else {
                  await FirebaseMessaging.instance.subscribeToTopic(topic);
                  await subscriptionRef.set({'subscribedAt': FieldValue.serverTimestamp()});
                  Toasts.displayToast("Subscribed to notifications!");
                }
                setState(() => isSubscribed = !isSubscribed);
              } catch (e) {
                Toasts.displayToast("Error: ${e.toString()}");
              }
            },
          ),
        ),
        const SizedBox(width: 12),
        _buildCircleIconButton(
          isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          onTap: () {
             setState(() => isLiked = !isLiked);
             if (isLiked) {
                context.read<PublishBloc>().add(
                  StaticsEvent(
                    userId: widget.series.episodes.firstOrNull?.userId ?? "",
                    uuid: widget.series.uuid,
                    field: "likes",
                  ),
                );
             }
             Toasts.displayToast(isLiked ? "Added to favorites" : "Removed");
          },
          color: isLiked ? Colors.red : null,
        ),
        const SizedBox(width: 12),
        _buildCircleIconButton(
          Icons.share_rounded,
          onTap: () => Toasts.displayToast("Link copied!"),
        ),
      ],
    );
  }

  Widget _buildMainActionButton(IconData icon, String label, {bool isPrimary = true, VoidCallback? onTap}) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
      style: ElevatedButton.styleFrom(
        backgroundColor: isPrimary ? AppColors.primary2 : Colors.grey.shade100,
        foregroundColor: isPrimary ? Colors.white : Colors.black87,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  Widget _buildCircleIconButton(IconData icon, {VoidCallback? onTap, Color? color}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(icon, color: color ?? Colors.black87, size: 22),
      ),
    );
  }

  void _showCommentsSheet(String uuid, String userId) {
    final TextEditingController commentController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "Comments",
              style: AppTextStyles.font16Black.copyWith(fontWeight: FontWeight.w900, fontSize: 20),
            ),
            const SizedBox(height: 20),
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40.0),
                child: Text("No comments yet. Start the conversation!", style: TextStyle(color: Colors.grey)),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: commentController,
                    decoration: InputDecoration(
                      hintText: "Write a comment...",
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filled(
                  onPressed: () {
                     if (commentController.text.isNotEmpty) {
                        final profileState = context.read<ProfileBloc>().state;
                        final username = profileState.userModel?.username ?? "User";
                        final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";

                        context.read<PublishBloc>().add(
                          StaticsEvent(
                            userId: userId,
                            uuid: uuid,
                            field: "reviews",
                            username: username,
                            review: commentController.text,
                            userID: currentUserId,
                            rate: 5.0,
                          ),
                        );
                        Navigator.pop(context);
                        Toasts.displayToast("Comment posted!");
                      }
                  },
                  icon: const Icon(Icons.send_rounded),
                  style: IconButton.styleFrom(backgroundColor: AppColors.primary2),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildEpisodesList(List<EpisodeModel> episodes) {
    if (episodes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.layers_clear_outlined, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text("No elements found in this category", style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 200),
      itemCount: episodes.length,
      itemBuilder: (context, index) {
        return _buildEpisodeItem(episodes[index]);
      },
    );
  }

  Widget _buildEpisodeItem(EpisodeModel ep) {
    bool isVideo = ep.contentType == ContentType.video;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: () {
            if (isVideo) {
              _playVideo(ep);
            } else {
              _onEpisodeSelected(ep);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _buildEpisodeThumbnail(ep, isVideo),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              ep.title,
                              style: AppTextStyles.font16Black.copyWith(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                letterSpacing: -0.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _buildTypeBadge(isVideo),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ep.description,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 14),
                      _buildEpisodeInteractions(ep),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEpisodeThumbnail(EpisodeModel ep, bool isVideo) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            image: DecorationImage(
              image: CachedNetworkImageProvider(ep.imageUrl),
              fit: BoxFit.cover,
            ),
          ),
        ),
        if (isVideo)
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.play_circle_fill_rounded,
              color: Colors.white,
              size: 40,
            ),
          )
        else
          Positioned(
            bottom: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
              ),
              child: const Icon(Icons.mic_rounded, color: AppColors.primary2, size: 16),
            ),
          ),
      ],
    );
  }

  Widget _buildTypeBadge(bool isVideo) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (isVideo ? Colors.blue : Colors.orange).withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isVideo ? "VIDEO" : "AUDIO",
        style: TextStyle(
          color: isVideo ? Colors.blue : Colors.orange,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildEpisodeInteractions(EpisodeModel ep) {
    return Row(
      children: [
        _buildEpisodeAction(
          Icons.favorite_rounded,
          "Like",
          onTap: () {
            context.read<PublishBloc>().add(
              StaticsEvent(
                userId: ep.userId ?? "",
                uuid: ep.uuid,
                field: "likes",
              ),
            );
            Toasts.displayToast("Liked!");
          },
        ),
        const SizedBox(width: 16),
        _buildEpisodeAction(
          Icons.chat_bubble_rounded,
          "Comment",
          onTap: () => _showCommentsSheet(ep.uuid, ep.userId ?? ""),
        ),
        const Spacer(),
        _buildBookmarkButton(ep),
      ],
    );
  }

  Widget _buildBookmarkButton(EpisodeModel ep) {
    return BlocBuilder<FavBloc, FavState>(
      builder: (context, state) {
        bool isFaved = state.favListUUIDS.contains(ep.uuid);
        return IconButton(
          constraints: const BoxConstraints(),
          padding: EdgeInsets.zero,
          onPressed: () {
            context.read<FavBloc>().add(
              ToggleFavEvent(
                episode: ep,
                podcastSerisec: widget.series.episodes,
              ),
            );
          },
          icon: Icon(
            isFaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            color: isFaved ? AppColors.primary2 : Colors.grey.shade400,
            size: 24,
          ),
        );
      },
    );
  }

  Widget _buildEpisodeAction(IconData icon, String label, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade400),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onEpisodeSelected(EpisodeModel podcast) async {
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

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar);

  final TabBar _tabBar;

  @override
  double get minExtent => _tabBar.preferredSize.height;

  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: Colors.white,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
