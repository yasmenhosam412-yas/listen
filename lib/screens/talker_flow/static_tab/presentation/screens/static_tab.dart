import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/session/app_session_reset.dart';
import 'package:liste/core/utils/app_brand.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/core/talker_chrome.dart';
import 'package:liste/screens/talker_flow/core/talker_nav.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/static_tab/presentation/widgets/analytics_plus_card.dart';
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
import 'package:liste/screens/talker_flow/writer_tab/data/article.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/articles_store.dart';

class StaticsTab extends StatefulWidget {
  const StaticsTab({super.key, this.writerMode = false});

  final bool writerMode;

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

  List<Article> _articles = [];
  bool _articlesLoading = false;

  @override
  void initState() {
    super.initState();
    context.read<ProfileBloc>().add(
      GetUserProfileEvent(uid: FirebaseAuth.instance.currentUser!.uid),
    );
    _scrollController.addListener(_onScroll);
    _loadArticles();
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

  Future<void> _loadArticles() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    if (mounted) setState(() => _articlesLoading = true);
    try {
      final items = await ArticlesStore().fetchMine(uid);
      if (!mounted) return;
      setState(() {
        _articles = items;
        _articlesLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _articlesLoading = false);
    }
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
                  final writerMode = widget.writerMode;
                  final isInitialLoading =
                      !writerMode &&
                      state.requestState == RequestState.loading;
                  final listToDisplay = isInitialLoading
                      ? _getMockList()
                      : (_expandedItems.isNotEmpty ||
                              _lastPublishedUuids != null
                          ? _expandedItems
                          : state.published)
                          .where((e) => e.isListableEpisode)
                          .toList();

                  final showEpisodes = !writerMode &&
                      (isInitialLoading ||
                          listToDisplay.isNotEmpty ||
                          _isLoadingRss);

                  if (writerMode) {
                    if (_articles.isEmpty && !_articlesLoading) {
                      return _buildEmptyState(forWriter: true);
                    }
                  } else if (listToDisplay.isEmpty &&
                      !isInitialLoading &&
                      !_isLoadingRss &&
                      _articles.isEmpty &&
                      !_articlesLoading) {
                    return _buildEmptyState();
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      if (!writerMode) {
                        context.read<PodcastBloc>().add(
                          const GetPublishEpisodeTalkerEvent(),
                        );
                      }
                      await _loadArticles();
                    },
                    color: HomePageTheme.inkPrimary,
                    backgroundColor: HomePageTheme.surface,
                    child: Skeletonizer(
                      enabled: isInitialLoading,
                      child: CustomScrollView(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          if (writerMode &&
                              (_articles.isNotEmpty || _articlesLoading))
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                              sliver: SliverToBoxAdapter(
                                child: _articlesLoading && _articles.isEmpty
                                    ? const Padding(
                                        padding:
                                            EdgeInsets.symmetric(vertical: 48),
                                        child: Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                      )
                                    : _buildArticleFlowChart(_articles),
                              ),
                            ),
                          if (showEpisodes) ...[
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                              sliver: SliverList(
                                delegate: SliverChildListDelegate([
                                  _buildFlowChart(listToDisplay),
                                  const SizedBox(height: 16),
                                  AnalyticsPlusCard(episodes: listToDisplay),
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
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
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
                                      padding:
                                          const EdgeInsets.only(bottom: 12),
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
                          ],
                          if (!writerMode &&
                              !_hasMoreRss &&
                              listToDisplay.isNotEmpty)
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
                          if (_articles.isNotEmpty ||
                              (!writerMode && _articlesLoading))
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                              sliver: SliverToBoxAdapter(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 12),
                                    _buildSectionHeader(
                                      AppTexts.articlePerformance,
                                      '${_articles.length}',
                                    ),
                                    const SizedBox(height: 14),
                                  ],
                                ),
                              ),
                            ),
                          if (!writerMode &&
                              _articlesLoading &&
                              _articles.isEmpty)
                            const SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 24),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                            ),
                          if (_articles.isNotEmpty)
                            SliverPadding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final article = _articles[index];
                                    return Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 12),
                                      child: _ArticleStatItem(article: article),
                                    );
                                  },
                                  childCount: _articles.length,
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
    return _buildMetricChart(
      points: [
        for (final ep in dataPoints)
          _MetricPoint(
            value: ep.stats.listenersCount,
            tooltip: '${ep.title}: ${ep.stats.listenersCount}',
          ),
      ],
      subtitle: AppTexts.last7EpisodesActivity,
      axisLabel: (index, count) =>
          AppTexts.episodeNumberShort('${count - index}'),
    );
  }

  Widget _buildArticleFlowChart(List<Article> articles) {
    final dataPoints = articles.take(7).toList();
    final views = articles.fold<int>(0, (sum, a) => sum + a.viewsCount);
    final likes = articles.fold<int>(0, (sum, a) => sum + a.likesCount);
    final comments = articles.fold<int>(0, (sum, a) => sum + a.commentsCount);

    return Column(
      children: [
        _WriterTotalsRow(views: views, likes: likes, comments: comments),
        const SizedBox(height: 16),
        _buildMetricChart(
          points: [
            for (final article in dataPoints)
              _MetricPoint(
                value: article.viewsCount +
                    article.likesCount +
                    article.commentsCount,
                tooltip:
                    '${article.title}: ${article.viewsCount} · ${article.likesCount} · ${article.commentsCount}',
              ),
          ],
          subtitle: AppTexts.last7ArticlesActivity,
          axisLabel: (index, count) =>
              AppTexts.articleNumberShort('${index + 1}'),
        ),
      ],
    );
  }

  Widget _buildMetricChart({
    required List<_MetricPoint> points,
    required String subtitle,
    required String Function(int index, int count) axisLabel,
  }) {
    if (points.isEmpty) return const SizedBox.shrink();

    String growthText = '+0%';
    var isPositive = true;
    if (points.length >= 2) {
      final latest = points[0].value;
      final previous = points[1].value;
      if (previous != 0) {
        final diff = ((latest - previous) / previous) * 100;
        isPositive = diff >= 0;
        growthText = '${isPositive ? '+' : ''}${diff.toStringAsFixed(1)}%';
      } else if (latest > 0) {
        growthText = '+100%';
      }
    }

    final maxVal = points.fold<int>(0, (m, p) => p.value > m ? p.value : m);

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
                            subtitle,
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
                    children: points.reversed.map((point) {
                      final denom = maxVal == 0 ? 1 : maxVal;
                      var heightFactor = point.value / denom;
                      if (heightFactor < 0.1) heightFactor = 0.1;
                      final isPeak = point.value == maxVal && maxVal > 0;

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
                                color: HomePageTheme.inkPrimary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                point.value.toString(),
                                style: TextStyle(
                                  color: HomePageTheme.canvas,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          Tooltip(
                            message: point.tooltip,
                            triggerMode: TooltipTriggerMode.tap,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 1000),
                              curve: Curves.elasticOut,
                              width: 28,
                              height: 120 * heightFactor,
                              decoration: BoxDecoration(
                                color: isPeak
                                    ? HomePageTheme.inkPrimary
                                    : HomePageTheme.inkPrimary.withValues(
                                        alpha: 0.28,
                                      ),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(12),
                                  bottom: Radius.circular(6),
                                ),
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
            children: points.reversed.toList().asMap().entries.map((entry) {
              return SizedBox(
                width: 32,
                child: Center(
                  child: Text(
                    axisLabel(entry.key, points.length),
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

  Widget _buildEmptyState({bool forWriter = false}) {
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
                color: HomePageTheme.surface,
                border: Border.all(color: HomePageTheme.hairline),
              ),
              child: Icon(
                forWriter ? Icons.edit_note_rounded : Icons.bar_chart_rounded,
                size: 40,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              forWriter ? AppTexts.noArticleStats : AppTexts.noStatsYet,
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
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: HomePageTheme.inkMuted,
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
    return TalkerPageHeader(
      icon: Icons.bar_chart_rounded,
      title: AppTexts.statics,
      subtitle: AppTexts.appNameStudio,
      leading: BlocBuilder<ProfileBloc, ProfileState>(
        builder: (context, state) {
          if (state.userModel == null) return const SizedBox.shrink();
          return TalkerIconButton(
            icon: Icons.swap_horiz_rounded,
            tooltip: AppTexts.switchListener,
            onTap: () {
              context.go(
                Routes.listenerHome,
                extra: state.userModel?.listeningCategories ?? [],
              );
            },
          );
        },
      ),
      actions: [
        TalkerIconButton(
          icon: Icons.translate_rounded,
          onTap: () => AppBrand.toggle(context),
        ),
        BlocBuilder<ProfileBloc, ProfileState>(
          builder: (context, state) {
            if (state.userModel == null) return const SizedBox.shrink();
            return TalkerIconButton(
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
        TalkerIconButton(
          icon: Icons.logout_rounded,
          color: const Color(0xFFC44536),
          onTap: () async {
            await AppSessionReset.logout(context);
            if (context.mounted) context.go(Routes.login);
          },
        ),
      ],
    );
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

class _ArticleStatItem extends StatelessWidget {
  const _ArticleStatItem({required this.article});

  final Article article;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HomePageTheme.hairline),
        boxShadow: HomePageTheme.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: HomePageTheme.canvas,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.menu_book_outlined,
              color: HomePageTheme.inkMuted,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.title,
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
                      val: article.viewsCount.toString(),
                    ),
                    const SizedBox(width: 12),
                    _MiniStat(
                      icon: Icons.favorite_border_rounded,
                      val: article.likesCount.toString(),
                    ),
                    const SizedBox(width: 12),
                    _MiniStat(
                      icon: Icons.comment_outlined,
                      val: article.commentsCount.toString(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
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

class _MetricPoint {
  const _MetricPoint({required this.value, required this.tooltip});

  final int value;
  final String tooltip;
}

class _WriterTotalsRow extends StatelessWidget {
  const _WriterTotalsRow({
    required this.views,
    required this.likes,
    required this.comments,
  });

  final int views;
  final int likes;
  final int comments;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _WriterTotalCard(
            icon: Icons.remove_red_eye_outlined,
            value: views.toString(),
            label: AppTexts.views,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _WriterTotalCard(
            icon: Icons.favorite_border_rounded,
            value: likes.toString(),
            label: AppTexts.likes,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _WriterTotalCard(
            icon: Icons.chat_bubble_outline_rounded,
            value: comments.toString(),
            label: AppTexts.comments,
          ),
        ),
      ],
    );
  }
}

class _WriterTotalCard extends StatelessWidget {
  const _WriterTotalCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HomePageTheme.hairline),
        boxShadow: HomePageTheme.cardShadow,
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: HomePageTheme.inkMuted),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 11,
              color: HomePageTheme.inkMuted,
            ),
          ),
        ],
      ),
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
