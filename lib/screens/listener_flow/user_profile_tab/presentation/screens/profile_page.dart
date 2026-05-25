import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/completed_screen.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/in_progress_screen.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/become_talker_banner.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/interests_section.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/listening_streak_card.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/weekly_insights_card.dart';
import 'package:liste/screens/listener_flow/widgets/listener_joy_banner.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/level_badge.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/no_plan_section.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/profile_app_bar.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/section_header.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/user_plan_list.dart';
import '../../../../../core/utils/bloc_enum.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';

class ListenerProfilePage extends StatefulWidget {
  final Function(
    EpisodeModel episode,
    Duration duration,
    List<EpisodeModel> episodes,
  )
  onSelectNew;

  final VoidCallback? onOpenFavourites;

  const ListenerProfilePage({
    super.key,
    required this.onSelectNew,
    this.onOpenFavourites,
  });

  @override
  State<ListenerProfilePage> createState() => _ListenerProfilePageState();
}

class _ListenerProfilePageState extends State<ListenerProfilePage> {
  int _streakRefreshKey = 0;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  void refresh() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      context.read<ProfileBloc>().add(GetUserProfileEvent(uid: uid));
      context.read<ProfileBloc>().add(GetUserPlanEvent(uid: uid));
      context.read<ProfileBloc>().add(GetUserProgressEvent());
      context.read<ProfileBloc>().add(GetUserCompletedEvent());
    }
    setState(() => _streakRefreshKey++);
  }

  @override
  Widget build(BuildContext context) {
    context.locale;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: () async {
        refresh();
      },
      backgroundColor: theme.colorScheme.surface,
      color: AppColors.primary2,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: BlocBuilder<ProfileBloc, ProfileState>(
          builder: (context, state) {
            final bool isInitialLoading =
                (state.profileState == RequestState.loading &&
                    state.userModel == null) ||
                (state.planState == RequestState.loading &&
                    state.userPlan == null);

            if (isInitialLoading) {
              return _buildLoadingSkeleton(isDark);
            }

            if (state.userModel == null) {
              final error = (state.error ?? "").toLowerCase();
              final isNetworkError =
                  error.contains("socket") ||
                  error.contains("network") ||
                  error.contains("unavailable");

              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isNetworkError
                            ? Icons.wifi_off_rounded
                            : Icons.error_outline_rounded,
                        size: 64,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isNetworkError
                            ? AppTexts.noInternet
                            : state.error ?? AppTexts.failedLoadProfile,
                        style: (isDark
                            ? AppTextStyles.font14White
                            : AppTextStyles.font16Black),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: 150,
                        child: CustomElevatedButton(
                          text: AppTexts.tryAgain,
                          onPressed: refresh,
                          backgroundColor: AppColors.primary2,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                ProfileAppBar(
                  state: state,
                  onRefresh: refresh,
                  onFavouritesTap: widget.onOpenFavourites ?? () {},
                  onInProgressTap: () => _showBottomSheet(
                    InProgressScreen(
                      onSelectNew: (e, d) => _onEpisodeSelected(
                        e,
                        Duration(milliseconds: d),
                        state.episodes ?? [],
                      ),
                    ),
                  ),
                  onCompletedTap: () => _showBottomSheet(
                    CompletedScreen(
                      onSelectNew: (e, d) => _onEpisodeSelected(
                        e,
                        Duration(milliseconds: d),
                        state.episodes ?? [],
                      ),
                    ),
                  ),
                ),
                const ListenerJoyBannerSliver(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      LevelBadge(state: state),
                      const SizedBox(height: 24),
                      ListeningStreakCard(key: ValueKey(_streakRefreshKey)),
                      const SizedBox(height: 24),
                      WeeklyInsightsCard(
                        completedEpisodes: state.userCompltedModel,
                        inProgressCount: state.userProgressModel?.length ?? 0,
                        onContinueListening:
                            (state.userProgressModel?.isNotEmpty ?? false)
                            ? () => _showBottomSheet(
                                InProgressScreen(
                                  onSelectNew: (e, d) => _onEpisodeSelected(
                                    e,
                                    Duration(milliseconds: d),
                                    state.episodes ?? [],
                                  ),
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(height: 24),
                      InterestsSection(
                        categories: state.userModel?.listeningCategories ?? [],
                      ),
                      const SizedBox(height: 24),
                      BecomeTalkerBanner(
                        categories: state.userModel?.listeningCategories ?? [],
                      ),
                      const SizedBox(height: 32),
                      SectionHeader(
                        title: AppTexts.listeningPlan,
                        trailing: state.userPlan?.isNotEmpty == true
                            ? "${state.userPlan!.length} ${AppTexts.items}"
                            : null,
                        trailingIcon: state.userPlan?.isNotEmpty == true
                            ? Icons.play_circle_fill_rounded
                            : null,
                        onTrailingTap: state.userPlan?.isNotEmpty == true
                            ? () {
                                if (state.userPlan!.isNotEmpty) {
                                  _onEpisodeSelected(
                                    state.userPlan!.first,
                                    Duration.zero,
                                    state.userPlan!,
                                  );
                                }
                              }
                            : null,
                      ),
                      const SizedBox(height: 16),
                      (state.userPlan == null || state.userPlan!.isEmpty)
                          ? const NoPlanSection()
                          : UserPlanList(
                              state: state,
                              onEpisodeSelected: _onEpisodeSelected,
                              onDeleteTap: (episode) =>
                                  _showDeleteConfirmDialog(context, episode),
                            ),
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showBottomSheet(Widget screen) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) =>
          BlocProvider.value(value: context.read<ProfileBloc>(), child: screen),
    );
  }

  Widget _buildLoadingSkeleton(bool isDark) {
    return Skeletonizer(
      enabled: true,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Column(
                children: [
                  const CircleAvatar(radius: 44),
                  const SizedBox(height: 14),
                  Container(
                    width: 140,
                    height: 16,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 90,
                    height: 12,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _skeletonBlock(height: 170, isDark: isDark),
                const SizedBox(height: 24),
                _skeletonBlock(height: 150, isDark: isDark),
                const SizedBox(height: 24),
                _skeletonBlock(height: 130, isDark: isDark),
                const SizedBox(height: 24),
                _skeletonBlock(height: 150, isDark: isDark),
                const SizedBox(height: 24),
                _skeletonBlock(height: 110, isDark: isDark),
                const SizedBox(height: 24),
                _skeletonBlock(height: 120, isDark: isDark),
                const SizedBox(height: 24),
                _skeletonBlock(height: 220, isDark: isDark),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _skeletonBlock({required double height, required bool isDark}) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? Colors.white24 : Colors.black12,
        borderRadius: BorderRadius.circular(24),
      ),
    );
  }

  Future<void> _onEpisodeSelected(
    EpisodeModel episode,
    Duration duration,
    List<EpisodeModel> episodes,
  ) async {
    final cache = PodcastProgressStore();
    final lastProgress = await cache.getProgress(episode.uuid);

    final planEpisodes = episodes
        .map((e) => e.copyWith(source: "Plan"))
        .toList();
    final planEpisode = episode.copyWith(source: "Plan");

    widget.onSelectNew(planEpisode, lastProgress ?? duration, planEpisodes);
  }

  void _showDeleteConfirmDialog(BuildContext context, dynamic episode) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          AppTexts.delete,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          AppTexts.sureE,
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white70
                : Colors.black54,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppTexts.cancel,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<ProfileBloc>().add(
                DeleteEvent(
                  episode?.uuid ?? "",
                  FirebaseAuth.instance.currentUser!.uid,
                ),
              );
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              AppTexts.yes,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
