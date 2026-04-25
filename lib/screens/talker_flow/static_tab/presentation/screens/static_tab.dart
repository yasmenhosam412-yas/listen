import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/global/rss_cache_manager.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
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

class StaticsTab extends StatefulWidget {
  const StaticsTab({super.key});

  @override
  State<StaticsTab> createState() => _StaticsTabState();
}

class _StaticsTabState extends State<StaticsTab> {
  List<PodcastEpisodePublishModel> _expandedItems = [];
  bool _isLoadingRss = false;
  String? _lastPublishedUuids;

  @override
  void initState() {
    super.initState();
    context.read<ProfileBloc>().add(
      GetUserProfileEvent(uid: FirebaseAuth.instance.currentUser!.uid),
    );
  }

  Future<void> _expandRssItems(List<PodcastEpisodePublishModel> items) async {
    if (items.isEmpty) {
      if (mounted) {
        setState(() {
          _expandedItems = [];
          _isLoadingRss = false;
        });
      }
      return;
    }

    bool hasRss = items.any((e) => e.contentType == ContentType.rss);
    if (!hasRss) {
      if (mounted) {
        setState(() {
          _expandedItems = items;
          _isLoadingRss = false;
        });
      }
      return;
    }

    if (mounted) setState(() => _isLoadingRss = true);

    final List<PodcastEpisodePublishModel> result = [];
    final Map<String, PodcastEpisodePublishModel> firestoreMap = {
      for (var e in items)
        if (e.contentType != ContentType.rss) e.uuid: e,
    };
    final Map<String, PodcastEpisodePublishModel> firestoreByMediaUrl = {
      for (var e in items)
        if (e.contentType != ContentType.rss && e.mediaUrl.isNotEmpty)
          e.mediaUrl: e,
    };
    final Set<String> processedUuids = {};

    for (var item in items) {
      if (item.contentType != ContentType.rss) continue;

      try {
        final cached = await RssCacheManager().getCachedPodcastEpisodes(
          item.mediaUrl,
        );

        List<PodcastEpisodePublishModel> episodes;
        if (cached != null) {
          episodes = cached;
        } else {
          final parsed = await RssParser.parseRss(
            item.mediaUrl,
            userId: item.userId.isNotEmpty ? item.userId : null,
          );
          episodes = parsed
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

          await RssCacheManager().cachePodcastEpisodes(item.mediaUrl, episodes);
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
            ),
          );
        }
      } catch (e) {
        debugPrint("Error expanding RSS: $e");
      }
    }

    for (var item in items) {
      if (item.contentType != ContentType.rss &&
          !processedUuids.contains(item.uuid)) {
        result.add(item);
        processedUuids.add(item.uuid);
      }
    }

    if (mounted) {
      setState(() {
        _expandedItems = result;
        _isLoadingRss = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppTexts.statics,
          style:
              (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black)
                  .copyWith(fontWeight: FontWeight.w900, fontSize: 20),
        ),
        centerTitle: false,
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: BlocBuilder<ProfileBloc, ProfileState>(
          builder: (context, state) {
            if (state.userModel != null) {
              return IconButton(
                tooltip: AppTexts.switchListener,
                onPressed: () {
                  context.push(
                    Routes.listenerHome,
                    extra: state.userModel?.listeningCategories ?? [],
                  );
                },
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primary2.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.swap_horiz_rounded,
                    color: AppColors.primary2,
                    size: 20,
                  ),
                ),
              );
            }
            return const SizedBox.shrink();
          },
        ),
        actions: [
          _buildActionIcon(
            icon: Icons.translate_rounded,
            onPressed: () => context.setLocale(
              context.locale.languageCode == "ar"
                  ? const Locale("en")
                  : const Locale("ar"),
            ),
          ),
          BlocBuilder<ProfileBloc, ProfileState>(
            builder: (context, state) {
              if (state.userModel != null) {
                return _buildActionIcon(
                  icon: Icons.settings_outlined,
                  onPressed: () async {
                    await context.pushNamed(
                      Routes.settings,
                      extra: state.userModel,
                    );
                    if (mounted) {
                      context.read<ProfileBloc>().add(
                        GetUserProfileEvent(
                          uid: FirebaseAuth.instance.currentUser!.uid,
                        ),
                      );
                    }
                  },
                );
              }
              return const SizedBox.shrink();
            },
          ),
          _buildActionIcon(
            icon: Icons.logout_rounded,
            color: Colors.redAccent,
            onPressed: () {
              context.go(Routes.login);
              FirebaseAuth.instance.signOut();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: BlocConsumer<PodcastBloc, PodcastTalkerState>(
        listener: (context, state) {
          final currentUuids = state.published.map((e) => e.uuid).join(',');
          if (_lastPublishedUuids != currentUuids) {
            _lastPublishedUuids = currentUuids;
            _expandRssItems(state.published);
          }
        },
        builder: (context, state) {
          final isInitialLoading = state.requestState == RequestState.loading;
          final listToDisplay = isInitialLoading
              ? _getMockList()
              : (_expandedItems.isNotEmpty || _lastPublishedUuids != null
                    ? _expandedItems
                    : state.published);

          if (listToDisplay.isEmpty && !isInitialLoading && !_isLoadingRss) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<ProfileBloc>().add(
                GetUserProfileEvent(
                  uid: FirebaseAuth.instance.currentUser!.uid,
                ),
              );
            },
            color: AppColors.primary2,
            backgroundColor: theme.colorScheme.surface,
            child: Skeletonizer(
              enabled: isInitialLoading || _isLoadingRss,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader(
                      AppTexts.episodePerformanceDetail,
                      null,
                    ),
                    const SizedBox(height: 16),
                    _buildFlowChart(listToDisplay),
                    const SizedBox(height: 32),
                    _buildSectionHeader(
                      AppTexts.episodePerformance,
                      "${listToDisplay.length} ${AppTexts.episodes}",
                    ),
                    const SizedBox(height: 16),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: listToDisplay.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final podcast = listToDisplay[index];
                        return InkWell(
                          onTap: isInitialLoading
                              ? null
                              : () => context.push(
                                  Routes.podcastDetails,
                                  extra: podcast,
                                ),
                          borderRadius: BorderRadius.circular(20),
                          child: _buildPodcastStatCard(podcast, isDark),
                        );
                      },
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFlowChart(List<PodcastEpisodePublishModel> episodes) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [Colors.grey.shade900, Colors.black]
              : [Colors.white, Colors.grey.shade50],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Performance Flow",
                    style: AppTextStyles.font16Black.copyWith(
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : Colors.black,
                      fontSize: 20,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 12,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "Last 7 episodes activity",
                        style: AppTextStyles.font14Grey.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: (isPositive ? Colors.green : Colors.red).withValues(
                    alpha: 0.1,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPositive
                          ? Icons.trending_up_rounded
                          : Icons.trending_down_rounded,
                      color: isPositive ? Colors.green : Colors.red,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      growthText,
                      style: TextStyle(
                        color: isPositive ? Colors.green : Colors.red,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 40),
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
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.03),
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
                                color: AppColors.primary2,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                ep.stats.listenersCount.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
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
                                          AppColors.primary2,
                                          const Color(0xFF6A11CB),
                                        ]
                                      : [
                                          AppColors.primary2.withValues(
                                            alpha: 0.7,
                                          ),
                                          AppColors.primary2.withValues(
                                            alpha: 0.3,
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
                                            alpha: 0.4,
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
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: dataPoints.reversed.toList().asMap().entries.map((entry) {
              return SizedBox(
                width: 32,
                child: Center(
                  child: Text(
                    "Ep ${dataPoints.length - entry.key}",
                    style: AppTextStyles.font14Grey.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white38 : Colors.grey.shade400,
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
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bar_chart_rounded, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 24),
          Text(
            AppTexts.noStatsYet,
            style: AppTextStyles.font16Black.copyWith(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, String? subtitle) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style:
              (isDark ? AppTextStyles.font16White : AppTextStyles.font16Black)
                  .copyWith(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        if (subtitle != null) ...[
          const SizedBox(width: 8),
          Text(
            subtitle,
            style: AppTextStyles.font14Grey.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.primary2,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPodcastStatCard(
    PodcastEpisodePublishModel podcast,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
          width: 2,
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: podcast.imageUrl.startsWith('http')
                ? CachedNetworkImage(
                    imageUrl: podcast.imageUrl,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: isDark
                          ? Colors.grey.shade800
                          : Colors.grey.shade100,
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: isDark
                          ? Colors.grey.shade800
                          : Colors.grey.shade100,
                      child: const Icon(
                        Icons.music_note_rounded,
                        color: Colors.grey,
                      ),
                    ),
                  )
                : (podcast.imageUrl.isEmpty
                      ? Container(
                          width: 60,
                          height: 60,
                          color: isDark
                              ? Colors.grey.shade800
                              : Colors.grey.shade200,
                        )
                      : Image.file(
                          File(podcast.imageUrl),
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                        )),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  podcast.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      (isDark
                              ? AppTextStyles.font14White
                              : AppTextStyles.font14Black)
                          .copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildMiniStat(
                      Icons.remove_red_eye_outlined,
                      podcast.stats.listenersCount.toString(),
                    ),
                    const SizedBox(width: 12),
                    _buildMiniStat(
                      Icons.favorite_border_rounded,
                      podcast.stats.likesCount.toString(),
                    ),
                    const SizedBox(width: 12),
                    _buildMiniStat(
                      Icons.star_outline_rounded,
                      podcast.stats.reviewsCount.toString(),
                    ),
                    const SizedBox(width: 12),
                    _buildMiniStat(
                      Icons.comment_outlined,
                      podcast.stats.commentsCount.toString(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        ],
      ),
    );
  }

  Widget _buildMiniStat(IconData icon, String val) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey),
        const SizedBox(width: 4),
        Text(
          val,
          style: AppTextStyles.font14Grey.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildActionIcon({
    required IconData icon,
    required VoidCallback onPressed,
    Color color = AppColors.primary2,
  }) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, color: color, size: 22),
    );
  }
}
