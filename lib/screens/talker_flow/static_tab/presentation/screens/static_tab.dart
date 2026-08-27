import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/session/app_session_reset.dart';
import 'package:liste/core/utils/app_brand.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/core/talker_nav.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_state.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../../../../core/routes/routes.dart';
import '../../../../../core/utils/bloc_enum.dart';
import '../../../../listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../../../../listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import '../../../../listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import '../../../../listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
import '../../../podcasts_tab/presentation/manager/podcast_event.dart';

class StaticsTab extends StatefulWidget {
  const StaticsTab({super.key});

  @override
  State<StaticsTab> createState() => _StaticsTabState();
}

class _StaticsTabState extends State<StaticsTab> {
  List<PodcastEpisodePublishModel> _expandedItems = [];
  bool _isLoadingRss = false;
  String? _lastPublishedUuids;

  final ScrollController _scrollController = ScrollController();
  bool _hasMoreRss = true;
  int _rssOffset = 0;
  final int _rssLimit = 20;

  @override
  void initState() {
    super.initState();
    context.read<ProfileBloc>().add(
      GetUserProfileEvent(uid: FirebaseAuth.instance.currentUser!.uid),
    );
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 400) {
      final state = context.read<PodcastBloc>().state;
      if (state.requestState == RequestState.loaded &&
          !_isLoadingRss &&
          _hasMoreRss) {
        _expandRssItems(state.published, isLoadMore: true);
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _expandRssItems(
    List<PodcastEpisodePublishModel> items, {
    bool isLoadMore = false,
  }) async {
    if (items.isEmpty) {
      if (mounted) {
        setState(() {
          _expandedItems = [];
          _isLoadingRss = false;
          _hasMoreRss = false;
        });
      }
      return;
    }

    bool hasRss = items.any((e) => e.isRssPlaceholder);
    if (!hasRss) {
      if (mounted) {
        setState(() {
          _expandedItems = items.where((e) => e.isListableEpisode).toList();
          _isLoadingRss = false;
          _hasMoreRss = false;
        });
      }
      return;
    }

    if (!isLoadMore) {
      _rssOffset = 0;
      _hasMoreRss = true;
    }

    if (mounted) setState(() => _isLoadingRss = true);

    try {
      final List<PodcastEpisodePublishModel> result = isLoadMore
          ? List.from(_expandedItems)
          : [];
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
                  imageUrl: ep.imageUrl.isNotEmpty
                      ? ep.imageUrl
                      : item.imageUrl,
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
          debugPrint("Error expanding RSS in stats: $e");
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
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final dockClearance = TalkerBottomNavBar.clearance(bottomPad);

    return Scaffold(
      backgroundColor: HomePageTheme.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _StatsTopBar(),
            Expanded(
              child: BlocConsumer<PodcastBloc, PodcastTalkerState>(
                listener: (context, state) {
                  final currentUuids =
                      state.published.map((e) => e.uuid).join(',');
                  if (_lastPublishedUuids != currentUuids) {
                    _lastPublishedUuids = currentUuids;
                    _expandRssItems(state.published);
                  }
                },
                buildWhen: (prev, curr) =>
                    prev.requestState != curr.requestState ||
                    prev.published != curr.published,
                builder: (context, state) {
                  final isInitialLoading =
                      state.requestState == RequestState.loading;
                  final listToDisplay = isInitialLoading
                      ? _getMockList()
                      : (_expandedItems.isNotEmpty ||
                              _lastPublishedUuids != null
                          ? _expandedItems
                          : state.published)
                          .where((e) => e.isListableEpisode)
                          .toList();

                  if (listToDisplay.isEmpty &&
                      !isInitialLoading &&
                      !_isLoadingRss) {
                    return _buildEmptyState();
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      context.read<PodcastBloc>().add(
                        const GetPublishEpisodeTalkerEvent(),
                      );
                    },
                    color: AppColors.primary2,
                    backgroundColor: HomePageTheme.surface,
                    child: Skeletonizer(
                      enabled: isInitialLoading,
                      child: CustomScrollView(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                            sliver: SliverList(
                              delegate: SliverChildListDelegate([
                                _buildFlowChart(listToDisplay),
                                const SizedBox(height: 28),
                                _buildSectionHeader(
                                  AppTexts.episodePerformance,
                                  null,
                                ),
                                const SizedBox(height: 14),
                              ]),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  if (index >= listToDisplay.length) {
                                    return const Skeletonizer(
                                      child: Card(child: ListTile()),
                                    );
                                  }
                                  final podcast = listToDisplay[index];
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _PodcastStatItem(
                                      podcast: podcast,
                                      isInitialLoading: isInitialLoading,
                                    ),
                                  );
                                },
                                childCount: listToDisplay.length +
                                    (_isLoadingRss ? 2 : 0),
                              ),
                            ),
                          ),
                          if (!_hasMoreRss && listToDisplay.isNotEmpty)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 24),
                                child: Center(
                                  child: Text(
                                    AppTexts.allEpisodesLoaded,
                                    style: TextStyle(
                                      color: HomePageTheme.inkMuted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          SliverToBoxAdapter(
                            child: SizedBox(height: dockClearance),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFlowChart(List<PodcastEpisodePublishModel> episodes) {
    final dataPoints = episodes.take(7).toList();
    if (dataPoints.isEmpty) return const SizedBox.shrink();

    String growthText = "+0%";
    bool isPositive = true;
    if (dataPoints.length >= 2) {
      int latest = dataPoints[0].stats.listenersCount;
      int previous = dataPoints[1].stats.listenersCount;
      if (previous != 0) {
        double diff = ((latest - previous) / previous) * 100;
        isPositive = diff >= 0;
        growthText = "${isPositive ? '+' : ''}${diff.toStringAsFixed(1)}%";
      } else if (latest > 0) {
        growthText = "+100%";
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: HomePageTheme.hairline),
        boxShadow: HomePageTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppTexts.performanceFlow,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: HomePageTheme.inkPrimary,
                        fontSize: 18,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 12,
                          color: HomePageTheme.inkMuted,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            AppTexts.last7EpisodesActivity,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: HomePageTheme.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: (isPositive ? const Color(0xFF2A9D8F) : Colors.red)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPositive
                          ? Icons.trending_up_rounded
                          : Icons.trending_down_rounded,
                      color: isPositive
                          ? const Color(0xFF2A9D8F)
                          : Colors.redAccent,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      growthText,
                      style: TextStyle(
                        color: isPositive
                            ? const Color(0xFF2A9D8F)
                            : Colors.redAccent,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 160,
            child: Stack(
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    3,
                    (index) => Container(
                      height: 1,
                      width: double.infinity,
                      color: HomePageTheme.hairline,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: dataPoints.reversed.map((ep) {
                      int maxVal = dataPoints
                          .map((e) => e.stats.listenersCount)
                          .reduce((a, b) => a > b ? a : b);
                      if (maxVal == 0) maxVal = 1;
                      double heightFactor = ep.stats.listenersCount / maxVal;
                      if (heightFactor < 0.1) heightFactor = 0.1;

                      bool isPeak =
                          ep.stats.listenersCount == maxVal && maxVal > 0;

                      return Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (isPeak)
                            Container(
                              margin: const EdgeInsets.only(bottom: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.primary,
                                    AppColors.primary2,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                ep.stats.listenersCount.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          Tooltip(
                            message:
                                "${ep.title}: ${ep.stats.listenersCount} listeners",
                            triggerMode: TooltipTriggerMode.tap,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 1000),
                              curve: Curves.elasticOut,
                              width: 28,
                              height: 120 * heightFactor,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: isPeak
                                      ? [
                                          AppColors.primary,
                                          AppColors.primary2,
                                        ]
                                      : [
                                          AppColors.primary2.withValues(
                                            alpha: 0.65,
                                          ),
                                          AppColors.primary.withValues(
                                            alpha: 0.25,
                                          ),
                                        ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(12),
                                  bottom: Radius.circular(6),
                                ),
                                boxShadow: isPeak
                                    ? [
                                        BoxShadow(
                                          color: AppColors.primary2.withValues(
                                            alpha: 0.35,
                                          ),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : [],
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: dataPoints.reversed.toList().asMap().entries.map((entry) {
              return SizedBox(
                width: 32,
                child: Center(
                  child: Text(
                    AppTexts.episodeNumberShort(
                      '${dataPoints.length - entry.key}',
                    ),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: HomePageTheme.inkMuted,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  List<PodcastEpisodePublishModel> _getMockList() {
    return List.generate(
      5,
      (index) => PodcastEpisodePublishModel(
        imageUrl: '',
        title: 'Podcast Title',
        desc: '',
        mediaUrl: '',
        userId: '',
        uuid: '$index',
        category: ListeningCategory.podcasts,
        reviewMdoel: [],
        stats: const EpisodeStats(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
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
                Icons.bar_chart_rounded,
                size: 40,
                color: AppColors.primary2,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              AppTexts.noStatsYet,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: HomePageTheme.inkPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, String? subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
            color: HomePageTheme.inkPrimary,
          ),
        ),
        if (subtitle != null && subtitle.isNotEmpty) ...[
          const SizedBox(width: 8),
          Text(
            subtitle,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.primary2,
              fontSize: 13,
            ),
          ),
        ],
      ],
    );
  }
}

class _StatsTopBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
      child: Row(
        children: [
          BlocBuilder<ProfileBloc, ProfileState>(
            builder: (context, state) {
              if (state.userModel == null) return const SizedBox(width: 8);
              return _StatsIconButton(
                icon: Icons.swap_horiz_rounded,
                tooltip: AppTexts.switchListener,
                onTap: () {
                  context.push(
                    Routes.listenerHome,
                    extra: state.userModel?.listeningCategories ?? [],
                  );
                },
              );
            },
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppTexts.statics,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
                Text(
                  AppTexts.appNameStudio,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          _StatsIconButton(
            icon: Icons.translate_rounded,
            onTap: () => AppBrand.toggle(context),
          ),
          BlocBuilder<ProfileBloc, ProfileState>(
            builder: (context, state) {
              if (state.userModel == null) return const SizedBox.shrink();
              return _StatsIconButton(
                icon: Icons.settings_outlined,
                onTap: () async {
                  await context.pushNamed(
                    Routes.settings,
                    extra: state.userModel,
                  );
                  if (context.mounted) {
                    context.read<ProfileBloc>().add(
                      GetUserProfileEvent(
                        uid: FirebaseAuth.instance.currentUser!.uid,
                      ),
                    );
                  }
                },
              );
            },
          ),
          _StatsIconButton(
            icon: Icons.logout_rounded,
            color: Colors.redAccent,
            onTap: () async {
              AppSessionReset.dispatchBlocResets(context);
              await AppSessionReset.clearLocalCaches();
              await AppSessionReset.signOutAuthProviders();
              if (context.mounted) context.go(Routes.login);
            },
          ),
        ],
      ),
    );
  }
}

class _StatsIconButton extends StatelessWidget {
  const _StatsIconButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.color = AppColors.primary2,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final button = Padding(
      padding: const EdgeInsetsDirectional.only(start: 4),
      child: Material(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: color, size: 20),
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

class _PodcastStatItem extends StatelessWidget {
  final PodcastEpisodePublishModel podcast;
  final bool isInitialLoading;

  const _PodcastStatItem({
    required this.podcast,
    required this.isInitialLoading,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isInitialLoading
          ? null
          : () => context.push(Routes.podcastDetails, extra: podcast),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: HomePageTheme.hairline),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: Row(
          children: [
            _PodcastImage(imageUrl: podcast.imageUrl),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    podcast.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _MiniStat(
                        icon: Icons.remove_red_eye_outlined,
                        val: podcast.stats.listenersCount.toString(),
                      ),
                      const SizedBox(width: 12),
                      _MiniStat(
                        icon: Icons.favorite_border_rounded,
                        val: podcast.stats.likesCount.toString(),
                      ),
                      const SizedBox(width: 12),
                      _MiniStat(
                        icon: Icons.star_outline_rounded,
                        val: podcast.stats.reviewsCount.toString(),
                      ),
                      const SizedBox(width: 12),
                      _MiniStat(
                        icon: Icons.comment_outlined,
                        val: podcast.stats.commentsCount.toString(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: HomePageTheme.inkMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _PodcastImage extends StatelessWidget {
  final String imageUrl;

  const _PodcastImage({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: imageUrl.startsWith('http')
          ? CachedNetworkImage(
              imageUrl: imageUrl,
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                width: 60,
                height: 60,
                color: HomePageTheme.canvas,
              ),
              errorWidget: (context, url, error) => Container(
                width: 60,
                height: 60,
                color: HomePageTheme.canvas,
                child: Icon(
                  Icons.music_note_rounded,
                  color: HomePageTheme.inkMuted,
                ),
              ),
            )
          : (imageUrl.isEmpty
                ? Container(
                    width: 60,
                    height: 60,
                    color: HomePageTheme.canvas,
                    child: Icon(
                      Icons.podcasts_rounded,
                      color: HomePageTheme.inkMuted,
                    ),
                  )
                : Image.file(
                    File(imageUrl),
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                  )),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String val;

  const _MiniStat({required this.icon, required this.val});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: HomePageTheme.inkMuted),
        const SizedBox(width: 4),
        Text(
          val,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12,
            color: HomePageTheme.inkMuted,
          ),
        ),
      ],
    );
  }
}
