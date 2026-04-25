import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/main.dart';
import 'package:audio_service/audio_service.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/global/rss_cache_manager.dart';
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
  bool showMiniPlayer = false;
  EpisodeModel? currentPodcast;
  List<EpisodeModel> currentPodcastEpisodes = [];

  List<EpisodeModel> _allEpisodes = [];
  bool _isLoadingRss = false;

  @override
  void initState() {
    super.initState();
    _allEpisodes = _syncEpisodesWithCurrentUser(
      List.from(widget.series.episodes),
    );
    _listenToAudioHandler();
    _checkAndFetchRss();
  }

  List<EpisodeModel> _syncEpisodesWithCurrentUser(List<EpisodeModel> episodes) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return episodes;

    bool containsUser(List<String> ids) => ids.contains(currentUserId);

    return episodes.map((ep) {
      return ep.copyWith(
        isLiked: ep.isLiked || containsUser(ep.interactions.likedUserIds),
        isCommented:
            ep.isCommented || containsUser(ep.interactions.commentedUserIds),
        isReviewed:
            ep.isReviewed || containsUser(ep.interactions.reviewedUserIds),
        isViewed: ep.isViewed,
      );
    }).toList();
  }

  String _stripHtmlTags(String htmlText) {
    RegExp exp = RegExp(r"<[^>]*>", multiLine: true, caseSensitive: true);
    return htmlText.replaceAll(exp, '').trim();
  }

  Future<void> _checkAndFetchRss() async {
    final rssEpisodes = _allEpisodes
        .where((e) => e.contentType == ContentType.rss)
        .toList();

    if (rssEpisodes.isEmpty) {
      return;
    }

    if (!mounted) return;
    setState(() => _isLoadingRss = true);

    try {
      final Map<String, EpisodeModel> firestoreMap = {
        for (var e in _allEpisodes)
          if (e.contentType != ContentType.rss) e.uuid: e,
      };
      final Map<String, EpisodeModel> firestoreByMediaUrl = {
        for (var e in _allEpisodes)
          if (e.contentType != ContentType.rss && e.mediaUrl.isNotEmpty)
            e.mediaUrl: e,
      };

      List<EpisodeModel> fetchedItems = [];
      List<String> uuidsToRemove = [];

      for (var rssEp in rssEpisodes) {
        final cached = await RssCacheManager().getCachedEpisodeModels(
          rssEp.mediaUrl,
        );

        List<EpisodeModel> items;
        if (cached != null && cached.isNotEmpty) {
          items = cached;
        } else {
          items = await RssParser.parseRss(
            rssEp.mediaUrl,
            userId: (rssEp.userId != null && rssEp.userId!.isNotEmpty)
                ? rssEp.userId
                : widget.userId,
          );
          if (items.isNotEmpty) {
            await RssCacheManager().cacheEpisodeModels(rssEp.mediaUrl, items);
          }
        }

        if (items.isNotEmpty) {
          for (var ep in items) {
            final existing =
                firestoreMap[ep.uuid] ?? firestoreByMediaUrl[ep.mediaUrl];
            fetchedItems.add(
              ep.copyWith(
                stats: existing?.stats,
                interactions: existing?.interactions,
                reviews: existing?.reviews,
                isLiked: existing?.isLiked,
                isCommented: existing?.isCommented,
                isReviewed: existing?.isReviewed,
                isViewed: existing?.isViewed,
              ),
            );
          }
          uuidsToRemove.add(rssEp.uuid);
        }
      }

      if (fetchedItems.isNotEmpty) {
        if (mounted) {
          setState(() {
            _allEpisodes.removeWhere((e) => uuidsToRemove.contains(e.uuid));
            final existingUrls = _allEpisodes.map((e) => e.mediaUrl).toSet();
            fetchedItems.removeWhere((e) => existingUrls.contains(e.mediaUrl));
            _allEpisodes.addAll(fetchedItems);
            _allEpisodes = _syncEpisodesWithCurrentUser(_allEpisodes);
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching RSS: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoadingRss = false);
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

    EpisodeModel updatedEp = podcast;
    final epIndex = _allEpisodes.indexWhere(
      (element) => element.uuid == podcast.uuid,
    );

    if (epIndex != -1 && !_allEpisodes[epIndex].isViewed) {
      updatedEp = _allEpisodes[epIndex].copyWith(
        isViewed: true,
        stats: _allEpisodes[epIndex].stats.copyWith(
          listenersCount: _allEpisodes[epIndex].stats.listenersCount + 1,
        ),
      );
      setState(() {
        currentPodcast = updatedEp;
        currentPodcastEpisodes = _allEpisodes;
        showMiniPlayer = true;
        _allEpisodes[epIndex] = updatedEp;
        // Explicitly refresh list reference to ensure UI reflects viewed status
        _allEpisodes = List.from(_allEpisodes); 
      });
    } else {
      setState(() {
        currentPodcast = podcast;
        currentPodcastEpisodes = _allEpisodes;
        showMiniPlayer = true;
      });
    }

    unawaited(
      audioHandler.updateMediaItem(
        MediaItem(
          id: updatedEp.mediaUrl,
          title: updatedEp.title,
          artUri: Uri.parse(updatedEp.imageUrl),
          displayDescription: _stripHtmlTags(updatedEp.description),
          extras: {
            'uuid': updatedEp.uuid,
            'userId': updatedEp.userId,
            'progress': progress?.inSeconds ?? 0,
            'contentType': updatedEp.contentType.name,
          },
        ),
      ),
    );

    widget.onSelectNew(updatedEp, progress ?? Duration.zero, _allEpisodes);

    if (!mounted) return;

    context.read<PublishBloc>().add(
      StaticsEvent(
        userId: (updatedEp.userId != null && updatedEp.userId!.isNotEmpty)
            ? updatedEp.userId!
            : widget.userId,
        uuid: updatedEp.uuid,
        field: "view",
        episode: updatedEp,
      ),
    );
  }

  void _showVideoOverlay(EpisodeModel episode) {
    EpisodeModel updatedEp = episode;
    final epIndex = _allEpisodes.indexWhere(
      (element) => element.uuid == episode.uuid,
    );
    
    if (epIndex != -1 && !_allEpisodes[epIndex].isViewed) {
      updatedEp = _allEpisodes[epIndex].copyWith(
        isViewed: true,
        stats: _allEpisodes[epIndex].stats.copyWith(
          listenersCount: _allEpisodes[epIndex].stats.listenersCount + 1,
        ),
      );
      setState(() {
        _allEpisodes[epIndex] = updatedEp;
        // Explicitly refresh list reference to ensure UI reflects viewed status
        _allEpisodes = List.from(_allEpisodes); 
      });
    }

    context.read<PublishBloc>().add(
      StaticsEvent(
        userId: (updatedEp.userId != null && updatedEp.userId!.isNotEmpty)
            ? updatedEp.userId!
            : widget.userId,
        uuid: updatedEp.uuid,
        field: "view",
        episode: updatedEp,
      ),
    );

    showDialog(
      context: context,
      builder: (context) => VideoOverlay(activeVideoEpisode: updatedEp),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        final updatedSeries = PodcastSeriesModel(
          uuid: widget.series.uuid,
          name: widget.series.name,
          description: widget.series.description,
          popularityRank: widget.series.popularityRank,
          imageUrl: widget.series.imageUrl,
          genres: widget.series.genres,
          episodes: _allEpisodes,
          rating: widget.series.rating,
          userId: widget.userId,
        );
        Navigator.of(context).pop(updatedSeries);
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Stack(
          children: [
            CustomScrollView(
              slivers: [
                _buildAppBar(),

                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      ChannelInfo(
                        series: PodcastSeriesModel(
                          uuid: widget.series.uuid,
                          name: widget.series.name,
                          description: widget.series.description,
                          popularityRank: widget.series.popularityRank,
                          imageUrl: widget.series.imageUrl,
                          genres: widget.series.genres,
                          episodes: _allEpisodes,
                          rating: widget.series.avgRating,
                          userId: widget.userId,
                        ),
                      ),
                    ],
                  ),
                ),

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
                        final currentUserId =
                            FirebaseAuth.instance.currentUser?.uid;
                        if (currentUserId == null) {
                          Toasts.displayToast("Please login first");
                          return;
                        }

                        EpisodeModel? updatedEpisode;

                        setState(() {
                          final epIndex = _allEpisodes.indexWhere(
                            (element) => element.uuid == e.uuid,
                          );
                          if (epIndex != -1) {
                            final targetEp = _allEpisodes[epIndex];
                            final bool isNowLiked = !targetEp.isLiked;
                            final nextInteractions = targetEp.interactions
                                .copyWith(
                                  likedUserIds: isNowLiked
                                      ? (List<String>.from(
                                          targetEp.interactions.likedUserIds,
                                        )..add(currentUserId))
                                      : (List<String>.from(
                                          targetEp.interactions.likedUserIds,
                                        )..removeWhere(
                                          (id) => id == currentUserId,
                                        )),
                                );
                            final nextEpisode = targetEp.copyWith(
                              isLiked: isNowLiked,
                              stats: targetEp.stats.copyWith(
                                likesCount: isNowLiked
                                    ? targetEp.stats.likesCount + 1
                                    : (targetEp.stats.likesCount - 1).clamp(
                                        0,
                                        999999,
                                      ),
                              ),
                              interactions: nextInteractions,
                            );
                            _allEpisodes[epIndex] = nextEpisode;
                            _allEpisodes = List.from(_allEpisodes); // Force refresh
                            updatedEpisode = nextEpisode;
                          }
                        });

                        context.read<PublishBloc>().add(
                          StaticsEvent(
                            userId:
                                (updatedEpisode?.userId != null &&
                                    updatedEpisode!.userId!.isNotEmpty)
                                ? updatedEpisode!.userId!
                                : ((e.userId != null && e.userId!.isNotEmpty)
                                      ? e.userId!
                                      : widget.userId),
                            uuid: updatedEpisode?.uuid ?? e.uuid,
                            field: "like",
                            userID: currentUserId,
                            episode: updatedEpisode ?? e,
                          ),
                        );
                      },
                      onComment: (e) => _showCommentsSheet(
                        e.uuid,
                        (e.userId != null && e.userId!.isNotEmpty)
                            ? e.userId!
                            : widget.userId,
                        e.reviews ?? [],
                        episode: e,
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
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      elevation: 0,
      backgroundColor: AppColors.primary2,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () {
          final updatedSeries = PodcastSeriesModel(
            uuid: widget.series.uuid,
            name: widget.series.name,
            description: widget.series.description,
            popularityRank: widget.series.popularityRank,
            imageUrl: widget.series.imageUrl,
            genres: widget.series.genres,
            episodes: _allEpisodes,
            rating: widget.series.rating,
            userId: widget.userId,
          );
          Navigator.of(context).pop(updatedSeries);
        },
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
                placeholder: (context, url) {
                  return Center(child: CircularProgressIndicator(color: AppColors.primary2,),);
                },
                errorWidget: (context, url, error) {
                  return Center(child: Icon(Icons.error),);
                },
              ),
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
    List<ReviewModel> reviews, {
    EpisodeModel? episode,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) {
        return CommentsBottomSheet(
          uuid: uuid,
          userId: userId,
          reviews: reviews,
          episode: episode,
        );
      },
    ).then((result) {
      if (result is ReviewModel && episode != null && mounted) {
        setState(() {
          final epIndex = _allEpisodes.indexWhere(
            (e) => e.uuid == episode.uuid,
          );
          if (epIndex != -1) {
            final targetEp = _allEpisodes[epIndex];
            final hasReviewedBefore = targetEp.isReviewed;
            final hasCommentedBefore = targetEp.isCommented;
            final existing = (targetEp.reviews ?? const <ReviewModel>[])
                .where((r) => r.userId != result.userId)
                .toList();
            existing.add(result);
            _allEpisodes[epIndex] = targetEp.copyWith(
              isReviewed: true,
              isCommented: true,
              stats: targetEp.stats.copyWith(
                reviewsCount: hasReviewedBefore
                    ? targetEp.stats.reviewsCount
                    : targetEp.stats.reviewsCount + 1,
                commentsCount: hasCommentedBefore
                    ? targetEp.stats.commentsCount
                    : targetEp.stats.commentsCount + 1,
              ),
              reviews: existing,
            );
            _allEpisodes = List.from(_allEpisodes); // Force refresh
          }
        });
      }
      _checkAndFetchRss();
    });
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
