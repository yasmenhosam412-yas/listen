import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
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

            return Column(
              children: [
                _PodcastSearchField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  searchQuery: _searchQuery,
                ),
                if (!isInitialLoading && state.published.isNotEmpty)
                  _AnnounceBanner(
                    episodes: _expandedItems.isNotEmpty
                        ? _expandedItems
                        : state.published,
                  ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refreshPublishedList,
                    backgroundColor: HomePageTheme.surface,
                    color: AppColors.primary2,
                    child: Skeletonizer(
                      enabled: isInitialLoading,
                      child: listToDisplay.isEmpty && !isInitialLoading && !_isLoadingRss
                          ? LayoutBuilder(
                              builder: (context, constraints) {
                                return SingleChildScrollView(
                                  physics: const AlwaysScrollableScrollPhysics(),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: constraints.maxHeight,
                                    ),
                                    child: const _EmptyPodcastsState(),
                                  ),
                                );
                              },
                            )
                          : GridView.builder(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(
                                16,
                                0,
                                16,
                                TalkerBottomNavBar.clearance(
                                  MediaQuery.paddingOf(context).bottom,
                                ),
                              ),
                              itemCount: listToDisplay.length + (_isLoadingRss ? 2 : 0),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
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
                                  allEpisodes: listToDisplay,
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
  final String searchQuery;

  const _PodcastSearchField({
    required this.controller,
    required this.onChanged,
    required this.searchQuery,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTexts.podcastsE,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppTexts.yourPodcastsAppearHere,
            style: TextStyle(
              fontSize: 12,
              color: HomePageTheme.inkMuted,
            ),
          ),
          const SizedBox(height: 12),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: HomePageTheme.isDark ? 0.22 : 0.04,
                  ),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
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
                  color: AppColors.primary2.withValues(alpha: 0.85),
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
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: HomePageTheme.hairline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: HomePageTheme.hairline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primary2],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.28),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.campaign_rounded,
                  color: Colors.white,
                  size: 26,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppTexts.announceBannerTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppTexts.announceBannerSubtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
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
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    AppTexts.announceBannerCta,
                    style: const TextStyle(
                      color: AppColors.primary2,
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
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: 0.18),
                    AppColors.primary2.withValues(alpha: 0.12),
                  ],
                ),
              ),
              child: const Icon(
                Icons.podcasts_rounded,
                size: 36,
                color: AppColors.primary2,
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
