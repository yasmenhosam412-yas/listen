import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_state.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/widgets/podcast_card.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../../../../core/routes/routes.dart';
import '../../../../../core/utils/bloc_enum.dart';
import '../manager/podcast_bloc.dart';

class PodcastTab extends StatefulWidget {
  const PodcastTab({super.key});

  @override
  State<PodcastTab> createState() => _PodcastTabState();
}

class _PodcastTabState extends State<PodcastTab> {
  List<PodcastEpisodePublishModel> _expandedItems = [];
  bool _isLoadingRss = false;
  String? _lastPublishedUuids;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  
  final ScrollController _scrollController = ScrollController();
  bool _hasMoreRss = true;
  int _rssOffset = 0;
  final int _rssLimit = 20;
  final Set<String> _sessionNotifiedRss = <String>{};

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 400) {
      final state = context.read<PodcastBloc>().state;
      if (state.requestState == RequestState.loaded && !_isLoadingRss && _hasMoreRss) {
        _expandRssItems(state.published, isLoadMore: true);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _expandRssItems(List<PodcastEpisodePublishModel> items, {bool isLoadMore = false}) async {
    if (!mounted) return;
    
    if (items.isEmpty) {
      setState(() {
        _expandedItems = [];
        _isLoadingRss = false;
        _hasMoreRss = false;
      });
      return;
    }

    bool hasRss = items.any((e) => e.contentType == ContentType.rss);
    if (!hasRss) {
      setState(() {
        _expandedItems = items;
        _isLoadingRss = false;
        _hasMoreRss = false;
      });
      return;
    }

    if (!isLoadMore) {
      _rssOffset = 0;
      _hasMoreRss = true;
    }

    setState(() => _isLoadingRss = true);

    try {
      final List<PodcastEpisodePublishModel> result = isLoadMore ? List.from(_expandedItems) : [];
      final Map<String, PodcastEpisodePublishModel> firestoreMap = {
        for (var e in items)
          if (e.contentType != ContentType.rss) e.uuid: e,
      };
      final Map<String, PodcastEpisodePublishModel> firestoreByMediaUrl = {
        for (var e in items)
          if (e.contentType != ContentType.rss && e.mediaUrl.isNotEmpty)
            e.mediaUrl: e,
      };
      final Set<String> processedUuids = {for (var e in result) e.uuid};

      for (var item in items) {
        if (item.contentType != ContentType.rss) continue;

        try {
          final parsed = await RssParser.parseRss(
            item.mediaUrl,
            userId: item.userId.isNotEmpty ? item.userId : null,
            limit: _rssLimit,
            offset: _rssOffset,
          );
          
          if (parsed.isEmpty) {
            _hasMoreRss = false;
            continue;
          }

          final episodes = parsed
              .map(
                (ep) => PodcastEpisodePublishModel(
                  imageUrl: ep.imageUrl.isNotEmpty ? ep.imageUrl : item.imageUrl,
                  title: ep.title,
                  desc: ep.description,
                  mediaUrl: ep.mediaUrl,
                  userId: ep.userId ?? item.userId,
                  uuid: ep.uuid,
                  category: item.category,
                  contentType: ContentType.audio,
                  reviewMdoel: [],
                ),
              )
              .toList();

          final ownerId = item.userId.isNotEmpty
              ? item.userId
              : (FirebaseAuth.instance.currentUser?.uid ?? '');
          if (!item.notificationsDisabled && ownerId.isNotEmpty) {
            for (final ep in episodes) {
              final existing =
                  firestoreMap[ep.uuid] ?? firestoreByMediaUrl[ep.mediaUrl];
              if (existing == null) {
                await _notifyNewRssEpisodeIfNeeded(ownerId, ep);
              }
            }
          }

          for (var ep in episodes) {
            if (processedUuids.contains(ep.uuid)) continue;
            processedUuids.add(ep.uuid);

            final existing =
                firestoreMap[ep.uuid] ?? firestoreByMediaUrl[ep.mediaUrl];
            result.add(
              ep.copyWith(
                stats: existing?.stats,
                interactions: existing?.interactions,
                reviewMdoel: existing?.reviewMdoel,
                notificationsDisabled: existing?.notificationsDisabled ?? false,
              ),
            );
          }
          
          if (parsed.length < _rssLimit) {
             _hasMoreRss = false;
          } else {
             _rssOffset += parsed.length;
          }
          
        } catch (e) {
          debugPrint("Error expanding RSS: $e");
        }
      }

      if (!isLoadMore) {
        for (var item in items) {
          if (item.contentType != ContentType.rss &&
              !processedUuids.contains(item.uuid)) {
            result.add(item);
            processedUuids.add(item.uuid);
          }
        }
      }

      if (mounted) {
        setState(() {
          _expandedItems = result;
          _isLoadingRss = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingRss = false);
    }
  }

  Future<void> _notifyNewRssEpisodeIfNeeded(
    String ownerId,
    PodcastEpisodePublishModel episode,
  ) async {
    final notifyKey = '$ownerId::${episode.uuid}';
    if (_sessionNotifiedRss.contains(notifyKey)) return;

    final markerRef = FirebaseFirestore.instance
        .collection("podcasts")
        .doc(ownerId)
        .collection("rss_notified_episodes")
        .doc(episode.uuid);

    try {
      final markerSnap = await markerRef.get();
      if (markerSnap.exists) {
        _sessionNotifiedRss.add(notifyKey);
        return;
      }

      final podcastDoc =
          await FirebaseFirestore.instance.collection("podcasts").doc(ownerId).get();
      final podcastName = podcastDoc.data()?['podcastName'] ?? "New RSS Episode";

      await NotificationService().sendNotification(
        topic: "podcast_$ownerId",
        title: "New RSS Episode from $podcastName",
        body: episode.title,
        data: {
          "podcastId": ownerId,
          "episodeId": episode.uuid,
          "type": "new_episode_rss",
        },
      );

      await markerRef.set({
        "episodeId": episode.uuid,
        "createdAt": FieldValue.serverTimestamp(),
      });
      _sessionNotifiedRss.add(notifyKey);
    } catch (e) {
      debugPrint("RSS notification error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    context.locale;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<PodcastBloc, PodcastTalkerState>(
          listenWhen: (prev, curr) => prev.published != curr.published || prev.requestState != curr.requestState,
          listener: (context, state) {
            final currentUuids = state.published.map((e) => e.uuid).join(',');

            if (_lastPublishedUuids != currentUuids) {
              _lastPublishedUuids = currentUuids;
              _expandRssItems(state.published);
            } else if (state.requestState == RequestState.loaded &&
                _expandedItems.isNotEmpty) {
              setState(() {
                _expandedItems = _expandedItems.map((expanded) {
                  final freshMatches = state.published.where(
                    (p) => p.uuid == expanded.uuid,
                  );
                  if (freshMatches.isNotEmpty) {
                    final fresh = freshMatches.first;
                    return expanded.copyWith(
                      notificationsDisabled: fresh.notificationsDisabled,
                      stats: fresh.stats,
                      interactions: fresh.interactions,
                      reviewMdoel: fresh.reviewMdoel,
                      isLiked: fresh.isLiked,
                      isCommented: fresh.isCommented,
                      isReviewed: fresh.isReviewed,
                      isViewed: fresh.isViewed,
                    );
                  }
                  return expanded;
                }).toList();
              });
            }
          },
          buildWhen: (prev, curr) => 
            prev.requestState != curr.requestState || 
            prev.published != curr.published,
          builder: (context, state) {
            final isInitialLoading = state.requestState == RequestState.loading;

            final allEpisodes = isInitialLoading
                ? _getMockList()
                : (_expandedItems.isNotEmpty || _lastPublishedUuids != null
                    ? _expandedItems
                    : state.published);

            final listToDisplay = allEpisodes.where((ep) {
              return ep.title.toLowerCase().contains(_searchQuery.toLowerCase());
            }).toList();

            return Column(
              children: [
                _PodcastSearchField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  isDark: isDark,
                  searchQuery: _searchQuery,
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      context.read<PodcastBloc>().add(const GetPublishEpisodeTalkerEvent());
                    },
                    backgroundColor: theme.colorScheme.surface,
                    color: AppColors.primary2,
                    child: Skeletonizer(
                      enabled: isInitialLoading,
                      child: listToDisplay.isEmpty && !isInitialLoading && !_isLoadingRss
                          ? const _EmptyPodcastsState()
                          : GridView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                              itemCount: listToDisplay.length + (_isLoadingRss ? 2 : 0),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 16,
                                crossAxisSpacing: 16,
                                childAspectRatio: 0.72,
                              ),
                              itemBuilder: (context, index) {
                                if (index >= listToDisplay.length) {
                                   return const Skeletonizer(child: Card());
                                }
                                final item = listToDisplay[index];
                                return _WrappedPodcastCard(
                                  item: item,
                                  published: state.published,
                                );
                              },
                            ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<PodcastEpisodePublishModel> _getMockList() {
    return List.generate(
      6,
      (index) => PodcastEpisodePublishModel(
        imageUrl: '',
        title: 'Loading Podcast Title',
        desc: 'Loading Description...',
        mediaUrl: '',
        userId: '',
        uuid: '$index',
        category: ListeningCategory.podcasts,
        reviewMdoel: [],
      ),
    );
  }
}

class _PodcastSearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool isDark;
  final String searchQuery;

  const _PodcastSearchField({
    required this.controller,
    required this.onChanged,
    required this.isDark,
    required this.searchQuery,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: isDark ? AppTextStyles.font14White : AppTextStyles.font14Black,
        decoration: InputDecoration(
          hintText: AppTexts.searchPodcasts,
          hintStyle: AppTextStyles.font14Grey,
          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary2),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                )
              : null,
          filled: true,
          fillColor: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _WrappedPodcastCard extends StatelessWidget {
  final PodcastEpisodePublishModel item;
  final List<PodcastEpisodePublishModel> published;

  const _WrappedPodcastCard({
    required this.item,
    required this.published,
  });

  @override
  Widget build(BuildContext context) {
    final bool isUserOwned = published.any(
      (e) => e.uuid == item.uuid && e.contentType != ContentType.rss,
    );

    return GestureDetector(
      onLongPress: isUserOwned ? () => _showDeleteDialog(context, item) : null,
      child: PodcastCard(
        episode: item,
        onTap: () {
          context.push(Routes.podcastDetails, extra: item);
        },
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, PodcastEpisodePublishModel item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Delete episode"),
        content: Text("Are you sure to delete this episode"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppTexts.cancel),
          ),
          TextButton(
            onPressed: () {
              context.read<PodcastBloc>().add(DeletePublishEpisodeTalkerEvent(item.uuid));
              Navigator.pop(context);
            },
            child: Text(AppTexts.delete, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _EmptyPodcastsState extends StatelessWidget {
  const _EmptyPodcastsState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.podcasts_rounded, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 24),
          Text(
            AppTexts.noPodcastsFound,
            style: AppTextStyles.font16Black.copyWith(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}
