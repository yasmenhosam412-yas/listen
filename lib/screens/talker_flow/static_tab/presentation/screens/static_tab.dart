import 'package:cloud_firestore/cloud_firestore.dart';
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
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_state.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../../core/routes/routes.dart';
import '../../../../../core/utils/bloc_enum.dart';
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

    List<PodcastEpisodePublishModel> result = [];
    for (var item in items) {
      result.add(item);

      if (item.contentType == ContentType.rss) {
        try {
          // Check Cache First
          final cached = await RssCacheManager().getCachedPodcastEpisodes(
            item.mediaUrl,
          );
          if (cached != null) {
            result.addAll(cached);
            continue;
          }

          final episodes = await RssParser.parseRss(
            item.mediaUrl,
            userId: item.userId,
          );

          List<PodcastEpisodePublishModel> fetchedItems = [];
          for (var ep in episodes) {
            // Fetch interactions from Firebase for each RSS episode
            final interactionDoc = await FirebaseFirestore.instance
                .collection("episode_interactions")
                .doc(ep.uuid)
                .get();

            List<ReviewModel> reviews = [];
            int revCount = 0;
            int likes = 0;
            int views = 0;
            int completions = 0;

            if (interactionDoc.exists) {
              final data = interactionDoc.data()!;
              revCount = data['reviews_count'] ?? 0;
              likes = data['likes'] ?? 0;
              views = data['viewers'] ?? 0;
              completions = data['completions'] ?? 0;

              final revSnap = await interactionDoc.reference
                  .collection("reviews")
                  .get();
              reviews = revSnap.docs
                  .map((d) => ReviewModel.fromMap(d.data()))
                  .toList();
            }

            fetchedItems.add(
              PodcastEpisodePublishModel(
                imageUrl: ep.imageUrl.isNotEmpty ? ep.imageUrl : item.imageUrl,
                title: ep.title,
                desc: ep.description,
                mediaUrl: ep.mediaUrl,
                userId: ep.userId ?? item.userId,
                uuid: ep.uuid,
                category: item.category,
                contentType: ContentType.audio,
                reviewsCount: revCount,
                viewers: views,
                completions: completions,
                likes: likes,
                reviewMdoel: reviews,
              ),
            );
          }

          if (fetchedItems.isNotEmpty) {
            result.addAll(fetchedItems);
            await RssCacheManager().cachePodcastEpisodes(
              item.mediaUrl,
              fetchedItems,
            );
          }
        } catch (e) {
          debugPrint("Error expanding RSS: $e");
        }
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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppTexts.statics,
          style: AppTextStyles.font16Black.copyWith(
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
        centerTitle: false,
        backgroundColor: Colors.white,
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
          int totalCompletions = 0;
          int totalReviews = 0;
          int totalLikes = 0;

          if (!isInitialLoading) {
            for (var podcast in listToDisplay) {
              totalViews += podcast.viewers;
              totalCompletions += podcast.completions;
              totalReviews += podcast.reviewsCount;
              totalLikes += podcast.likes;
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
            backgroundColor: Colors.white,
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
                    _buildSectionHeader("Overview", null),
                    const SizedBox(height: 16),
                    _buildSummaryGrid(
                      totalViews,
                      totalCompletions,
                      totalReviews,
                      totalLikes,
                    ),
                    const SizedBox(height: 32),
                    _buildSectionHeader(
                      AppTexts.episodePerformance,
                      "${listToDisplay.length} Episodes",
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
        title: 'Loading Podcast Title',
        desc: 'Loading Description...',
        mediaUrl: '',
        userId: '',
        uuid: '$index',
        category: ListeningCategory.podcasts,
        reviewsCount: 0,
        viewers: 0,
        completions: 0,
        likes: 0,
        reviewMdoel: [],
      ),
    );
  }

  Widget _buildActionIcon({
    required IconData icon,
    required VoidCallback onPressed,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 22, color: color ?? Colors.black87),
        style: IconButton.styleFrom(
          backgroundColor: Colors.grey.withValues(alpha: 0.05),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, String? trailing) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: AppTextStyles.font16Black.copyWith(
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
        if (trailing != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary2.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              trailing,
              style: AppTextStyles.font14Black.copyWith(
                color: AppColors.primary2,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSummaryGrid(int views, int completions, int reviews, int likes) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.2,
      children: [
        _buildSummaryCard(
          AppTexts.views,
          views.toString(),
          Icons.remove_red_eye_rounded,
          AppColors.primary,
          const Color(0xFFE3F2FD),
        ),
        _buildSummaryCard(
          AppTexts.completions,
          completions.toString(),
          Icons.bolt_rounded,
          Colors.green,
          const Color(0xFFE8F5E9),
        ),
        _buildSummaryCard(
          AppTexts.reviews,
          reviews.toString(),
          Icons.comment_rounded,
          Colors.orange,
          const Color(0xFFFFF3E0),
        ),
        _buildSummaryCard(
          AppTexts.likes,
          likes.toString(),
          Icons.favorite_rounded,
          Colors.redAccent,
          const Color(0xFFFFEBEE),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String label,
    String value,
    IconData icon,
    Color color,
    Color bgColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const Spacer(),
          Text(
            value,
            style: AppTextStyles.font16Black.copyWith(
              fontWeight: FontWeight.w900,
              fontSize: 22,
            ),
          ),
          Text(
            label,
            style: AppTextStyles.font14Grey.copyWith(
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPodcastStatCard(PodcastEpisodePublishModel podcast) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              podcast.imageUrl,
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 60,
                height: 60,
                color: Colors.grey.shade200,
                child: const Icon(Icons.mic_rounded, color: Colors.grey),
              ),
            ),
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
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildMiniStat(
                      Icons.remove_red_eye_rounded,
                      podcast.viewers.toString(),
                    ),
                    const SizedBox(width: 12),
                    _buildMiniStat(
                      Icons.bolt_rounded,
                      podcast.completions.toString(),
                    ),
                    const SizedBox(width: 12),
                    _buildMiniStat(
                      Icons.favorite_rounded,
                      podcast.likes.toString(),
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

  Widget _buildMiniStat(IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade400),
        const SizedBox(width: 4),
        Text(
          value,
          style: AppTextStyles.font14Grey.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Icon(
              Icons.analytics_outlined,
              size: 64,
              color: Colors.grey.shade300,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "No data yet",
            style: AppTextStyles.font16Black.copyWith(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Stats will appear once you have listeners",
            style: AppTextStyles.font14Grey,
          ),
        ],
      ),
    );
  }
}
