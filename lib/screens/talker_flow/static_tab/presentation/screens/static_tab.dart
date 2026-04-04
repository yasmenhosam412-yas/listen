import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/paddings.dart';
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
    context.locale;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppTexts.statics, style: AppTextStyles.font16Black),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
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
                icon: Icon(Icons.switch_right_sharp),
              );
            }
            if (state.profileState == RequestState.loading) {
              return Center(
                child: CircularProgressIndicator(color: AppColors.primary2),
              );
            }
            return SizedBox.shrink();
          },
        ),
        actions: [
          IconButton(
            onPressed: () {
              context.go(Routes.login);
              FirebaseAuth.instance.signOut();
            },
            icon: const Icon(Icons.logout),
          ),
          IconButton(
            onPressed: () => context.setLocale(
              context.locale.languageCode == "ar"
                  ? const Locale("en")
                  : const Locale("ar"),
            ),
            icon: const Icon(Icons.language),
          ),
          BlocBuilder<ProfileBloc, ProfileState>(
            builder: (context, state) {
              if (state.userModel != null) {
                return IconButton(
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
                  icon: const Icon(Icons.settings),
                );
              }
              if (state.profileState == RequestState.loading) {
                return Center(
                  child: CircularProgressIndicator(color: AppColors.primary2),
                );
              }
              return SizedBox.shrink();
            },
          ),
        ],
      ),
      body: BlocBuilder<PodcastBloc, PodcastTalkerState>(
        builder: (context, state) {
          if (state.published.isEmpty) {
            return Center(
              child: Text(
                AppTexts.noStatsYet,
                style: AppTextStyles.font16Black,
                textAlign: TextAlign.center,
              ),
            );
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

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppPadding.medium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSummarySection(
                  totalViews,
                  totalCompletions,
                  totalReviews,
                  totalLikes,
                ),
                const SizedBox(height: 24),
                Text(
                  AppTexts.episodePerformance,
                  style: AppTextStyles.font16Black,
                ),
                const SizedBox(height: 16),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.published.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final podcast = state.published[index];
                    return _buildPodcastStatCard(podcast);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummarySection(
    int views,
    int completions,
    int reviews,
    int likes,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                AppTexts.views,
                views.toString(),
                Icons.remove_red_eye_outlined,
                AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                AppTexts.completions,
                completions.toString(),
                Icons.check_circle_outline,
                Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                AppTexts.reviews,
                reviews.toString(),
                Icons.star_outline,
                AppColors.amber,
              ),
            ),

          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.font16Black.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: AppTextStyles.font14Black.copyWith(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPodcastStatCard(dynamic podcast) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              podcast.imageUrl,
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 60,
                height: 60,
                color: Colors.grey[200],
                child: const Icon(Icons.music_note, color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  podcast.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.font16Black,
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildSmallStat(
                      Icons.remove_red_eye_outlined,
                      podcast.viewers.toString(),
                    ),
                    _buildSmallStat(
                      Icons.check_circle_outline,
                      podcast.completions.toString(),
                    ),
                    _buildSmallStat(
                      Icons.star_outline,
                      podcast.reviewsCount.toString(),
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

  Widget _buildSmallStat(IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey),
        const SizedBox(width: 4),
        Text(
          value,
          style: AppTextStyles.font14Black.copyWith(fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
