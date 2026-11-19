import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/monetization/creator_access.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/core/rss_follower_notify.dart';
import 'package:liste/screens/talker_flow/core/talker_chrome.dart';
import 'package:liste/screens/talker_flow/core/talker_nav.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_state.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/widgets/announce_episode_sheet.dart';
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

  Future<void> _refreshPublishedList() async {
    if (!mounted) return;
    final bloc = context.read<PodcastBloc>();
    final done = bloc.stream.firstWhere(
      (s) =>
          s.requestState == RequestState.loaded ||
          s.requestState == RequestState.error,
    );
    bloc.add(const GetPublishEpisodeTalkerEvent());
    await done;
    if (!mounted) return;
    await _expandRssItems(bloc.state.published);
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

    bool hasRss = items.any((e) => e.isRssPlaceholder);
    if (!hasRss) {
      setState(() {
        _expandedItems = items.where((e) => e.isListableEpisode).toList();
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
        if (!item.isRssPlaceholder) continue;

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
                  isFromRss: true,
                ),
              )
              .toList();

          for (var ep in episodes) {
            if (!ep.isListableEpisode) continue;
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
                categoryName: existing?.categoryName,
              ),
            );
          }

          if (parsed.length < _rssLimit) {
             _hasMoreRss = false;
          } else {
             _rssOffset += parsed.length;
          }

          if (!isLoadMore) {
            final ownerId = (item.userId.trim().isNotEmpty
                    ? item.userId
                    : parsed.first.userId ?? '')
                .trim();
            if (ownerId.isNotEmpty) {
              unawaited(
                RssFollowerNotify.syncNewEpisodes(
                  publisherUserId: ownerId,
                  feedUrl: item.mediaUrl,
                  parsedNewestFirst: parsed,
                ),
              );
            }
          }
        } catch (e) {
          debugPrint("Error expanding RSS: $e");
        }
      }

      if (!isLoadMore) {
        for (var item in items) {
          if (item.isListableEpisode &&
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

  @override
  Widget build(BuildContext context) {
    context.locale;

    return Scaffold(
      backgroundColor: HomePageTheme.canvas,
      body: SafeArea(
        bottom: false,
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
                final published = state.published;
                _expandedItems = _expandedItems
                    .where(
                      (e) =>
                          e.isFromRss ||
                          published.any((p) => p.uuid == e.uuid),
                    )
                    .map((expanded) {
                      final freshMatches = published.where(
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
                    })
                    .toList();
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
              if (!ep.isListableEpisode) return false;
              return ep.title.toLowerCase().contains(_searchQuery.toLowerCase());
            }).toList();

            final bottomPad = TalkerBottomNavBar.clearance(
              MediaQuery.paddingOf(context).bottom,
            );
            final showEmpty = listToDisplay.isEmpty &&
                !isInitialLoading &&
                !_isLoadingRss;

            return RefreshIndicator(
              onRefresh: _refreshPublishedList,
              backgroundColor: HomePageTheme.surface,
              color: HomePageTheme.inkPrimary,
              child: Skeletonizer(
                enabled: isInitialLoading,
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _PodcastSearchField(
                        controller: _searchController,
                        onChanged: (value) =>
                            setState(() => _searchQuery = value),
                        searchQuery: _searchQuery,
                      ),
                    ),
                    if (!isInitialLoading && state.published.isNotEmpty)
                      SliverToBoxAdapter(
                        child: _AnnounceBanner(
                          episodes: _expandedItems.isNotEmpty
                              ? _expandedItems
                              : state.published,
                        ),
                      ),
                    if (showEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(
                          padding: EdgeInsets.only(bottom: bottomPad),
                          child: const _EmptyPodcastsState(),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.72,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              if (index >= listToDisplay.length) {
                                return const Skeletonizer(child: Card());
                              }
                              final item = listToDisplay[index];
                              return _WrappedPodcastCard(
                                item: item,
                                published: state.published,
                                allEpisodes: listToDisplay,
                              );
                            },
                            childCount: listToDisplay.length +
                                (_isLoadingRss ? 2 : 0),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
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
  final String searchQuery;

  const _PodcastSearchField({
    required this.controller,
    required this.onChanged,
    required this.searchQuery,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TalkerPageHeader(
          icon: Icons.podcasts_rounded,
          title: AppTexts.podcastsE,
          subtitle: AppTexts.yourPodcastsAppearHere,
        ),
        if (!context.watch<PremiumCubit>().unlocksNonCore)
          TalkerQuotaBanner(
            label: AppTexts.premiumCreatorEpisodeQuota(
              context.watch<PodcastBloc>().state.published.length,
              MonetizationConfig.freeCreatorEpisodeLimit,
            ),
            onTap: () => CreatorAccess.openPaywall(context),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
              boxShadow: HomePageTheme.cardShadow,
            ),
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: HomePageTheme.inkPrimary,
              ),
              decoration: InputDecoration(
                hintText: AppTexts.searchPodcasts,
                hintStyle: TextStyle(color: HomePageTheme.inkMuted),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: HomePageTheme.inkPrimary.withValues(alpha: 0.5),
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: HomePageTheme.inkMuted,
                        ),
                        onPressed: () {
                          controller.clear();
                          onChanged('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: HomePageTheme.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
                  borderSide: BorderSide(color: HomePageTheme.hairline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
                  borderSide: BorderSide(color: HomePageTheme.hairline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
                  borderSide: BorderSide(
                    color: HomePageTheme.inkPrimary,
                    width: 1.2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AnnounceBanner extends StatelessWidget {
  const _AnnounceBanner({required this.episodes});

  final List<PodcastEpisodePublishModel> episodes;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => AnnounceEpisodeSheet.show(
            context,
            episodes: episodes,
          ),
          borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
          child: Ink(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
              color: HomePageTheme.inkPrimary,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.campaign_rounded,
                  color: HomePageTheme.canvas,
                  size: 26,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppTexts.announceBannerTitle,
                        style: TextStyle(
                          color: HomePageTheme.canvas,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppTexts.announceBannerSubtitle,
                        style: TextStyle(
                          color: HomePageTheme.canvas.withValues(alpha: 0.78),
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: HomePageTheme.canvas,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    AppTexts.announceBannerCta,
                    style: TextStyle(
                      color: HomePageTheme.inkPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WrappedPodcastCard extends StatelessWidget {
  final PodcastEpisodePublishModel item;
  final List<PodcastEpisodePublishModel> published;
  final List<PodcastEpisodePublishModel> allEpisodes;

  const _WrappedPodcastCard({
    required this.item,
    required this.published,
    required this.allEpisodes,
  });

  @override
  Widget build(BuildContext context) {
    final bool isUserOwned = !item.isFromRss &&
        published.any(
          (e) => e.uuid == item.uuid && e.contentType != ContentType.rss,
        );

    return GestureDetector(
      onLongPress: isUserOwned ? () => _showDeleteDialog(context, item) : null,
      child: PodcastCard(
        episode: item,
        onTap: () {
          context.push(Routes.podcastDetails, extra: item);
        },
        onAnnounce: isUserOwned
            ? () => AnnounceEpisodeSheet.show(
                  context,
                  episodes: allEpisodes.isNotEmpty ? allEpisodes : published,
                  initialEpisode: item,
                )
            : null,
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, PodcastEpisodePublishModel item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppTexts.deleteEpisodeTitle),
        content: Text(AppTexts.deleteEpisodeConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppTexts.cancel),
          ),
          TextButton(
            onPressed: () {
              context
                  .read<PodcastBloc>()
                  .add(DeletePublishEpisodeTalkerEvent(item.uuid));
              Navigator.pop(context);
            },
            child: Text(
              AppTexts.delete,
              style: const TextStyle(color: Colors.red),
            ),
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: HomePageTheme.surface,
                shape: BoxShape.circle,
                border: Border.all(color: HomePageTheme.hairline),
              ),
              child: Icon(
                Icons.podcasts_rounded,
                size: 36,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              AppTexts.noPodcastsFound,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
