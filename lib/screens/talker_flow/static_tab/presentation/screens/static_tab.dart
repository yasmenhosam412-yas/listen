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
      for (var e in items) if (e.contentType != ContentType.rss) e.uuid: e
    };
    final Map<String, PodcastEpisodePublishModel> firestoreByMediaUrl = {
      for (var e in items)
        if (e.contentType != ContentType.rss && e.mediaUrl.isNotEmpty) e.mediaUrl: e,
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
            // Ensure parsed RSS episodes keep the owner id for interaction saves.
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

          final existing = firestoreMap[ep.uuid] ?? firestoreByMediaUrl[ep.mediaUrl];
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

    // Add remaining Firestore items (native uploads that are NOT RSS episodes)
    for (var item in items) {
      if (item.contentType != ContentType.rss && !processedUuids.contains(item.uuid)) {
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

          int totalViews = 0;
          int totalReviews = 0;
          int totalLikes = 0;
          int totalComments = 0;

          if (!isInitialLoading) {
            for (var podcast in listToDisplay) {
              totalViews += podcast.stats.listenersCount;
              totalReviews += podcast.stats.reviewsCount;
              totalLikes += podcast.stats.likesCount;
              totalComments += podcast.stats.commentsCount;
            }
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
                    _buildSectionHeader(AppTexts.overview, null),
                    const SizedBox(height: 16),
                    _buildSummaryGrid(
                      totalViews,
                      totalComments,
                      totalReviews,
                      totalLikes,
                    ),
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
                          child: _buildPodcastStatCard(podcast),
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: AppTextStyles.font16Black.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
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

  Widget _buildSummaryGrid(int views, int comments, int revs, int likes) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.6,
      children: [
        _buildStatTile(
          AppTexts.views,
          views.toString(),
          Icons.remove_red_eye_outlined,
          AppColors.primary2,
        ),
        _buildStatTile(
          AppTexts.comments,
          comments.toString(),
          Icons.comment_outlined,
          Colors.blue,
        ),
        _buildStatTile(
          AppTexts.reviews,
          revs.toString(),
          Icons.star_outline_rounded,
          AppColors.amber,
        ),
        _buildStatTile(
          AppTexts.likes,
          likes.toString(),
          Icons.favorite_border_rounded,
          Colors.redAccent,
        ),
      ],
    );
  }

  Widget _buildStatTile(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppTextStyles.font14Grey.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: AppTextStyles.font16Black.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPodcastStatCard(PodcastEpisodePublishModel podcast) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100, width: 2),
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
                      color: Colors.grey.shade100,
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: Colors.grey.shade100,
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
                          color: Colors.grey.shade200,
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
                  style: AppTextStyles.font14Black.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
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
