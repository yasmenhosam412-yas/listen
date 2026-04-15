import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_state.dart';

import '../../../../../core/routes/routes.dart';
import '../../../../listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import '../../../../listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import '../../../../listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';

class StaticsTab extends StatefulWidget {
  const StaticsTab({super.key});

  @override
  State<StaticsTab> createState() => _StaticsTabState();
}

class _StaticsTabState extends State<StaticsTab> {
  @override
  void initState() {
    super.initState();
    context.read<ProfileBloc>().add(
          GetUserProfileEvent(uid: FirebaseAuth.instance.currentUser!.uid),
        );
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
                    color: AppColors.primary2.withOpacity(0.1),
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
      body: BlocBuilder<PodcastBloc, PodcastTalkerState>(
        builder: (context, state) {
          if (state.published.isEmpty) {
            return _buildEmptyState();
          }

          int totalViews = 0;
          int totalCompletions = 0;
          int totalReviews = 0;
          int totalLikes = 0;

          for (var podcast in state.published) {
            totalViews += podcast.viewers;
            totalCompletions += podcast.completions;
            totalReviews += podcast.reviewsCount;
            totalLikes += podcast.likes;
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<ProfileBloc>().add(
                    GetUserProfileEvent(
                        uid: FirebaseAuth.instance.currentUser!.uid),
                  );
            },
            color: AppColors.primary2,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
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
                    "${state.published.length} Episodes",
                  ),
                  const SizedBox(height: 16),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: state.published.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final podcast = state.published[index];
                      return _buildPodcastStatCard(podcast);
                    },
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          );
        },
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
          backgroundColor: Colors.grey.withOpacity(0.05),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
              color: AppColors.primary2.withOpacity(0.1),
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

  Widget _buildSummaryGrid(
    int views,
    int completions,
    int reviews,
    int likes,
  ) {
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
          Icons.auto_awesome_rounded,
          Colors.orange,
          const Color(0xFFFFF3E0),
        ),
        _buildSummaryCard(
          "Likes",
          likes.toString(),
          Icons.favorite_rounded,
          Colors.pink,
          const Color(0xFFFCE4EC),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
    Color bgColor,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            top: -10,
            child: Icon(
              icon,
              size: 80,
              color: color.withOpacity(0.03),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: AppTextStyles.font16Black.copyWith(
                        fontWeight: FontWeight.w900,
                        fontSize: 22,
                      ),
                    ),
                    Text(
                      title,
                      style: AppTextStyles.font14Black.copyWith(
                        color: Colors.grey.shade500,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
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

  Widget _buildPodcastStatCard(dynamic podcast) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    podcast.imageUrl,
                    width: 70,
                    height: 70,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 70,
                      height: 70,
                      color: Colors.grey[100],
                      child: const Icon(Icons.music_note_rounded, color: Colors.grey),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    podcast.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.font16Black.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSmallStat(
                        Icons.remove_red_eye_outlined,
                        podcast.viewers.toString(),
                        AppColors.primary,
                      ),
                      _buildSmallStat(
                        Icons.bolt_rounded,
                        podcast.completions.toString(),
                        Colors.green,
                      ),
                      _buildSmallStat(
                        Icons.auto_awesome_rounded,
                        podcast.reviewsCount.toString(),
                        Colors.orange,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSmallStat(IconData icon, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            value,
            style: AppTextStyles.font14Black.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.analytics_outlined,
              size: 80,
              color: Colors.grey.shade300,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            AppTexts.noStatsYet,
            style: AppTextStyles.font16Black.copyWith(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            "Start publishing to see your growth",
            style: AppTextStyles.font14Black.copyWith(
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }
}
