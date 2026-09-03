import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/premium_profile_card.dart';
import 'package:liste/core/global/listening_streak_store.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/core/widgets/nav_shape.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_cubit.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_state.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/pages/offline_library_screen.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/widgets/offline_library_entry_card.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/completed_screen.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/in_progress_screen.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/become_talker_banner.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/challenges_section.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/daily_listening_goal_card.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/interests_section.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/level_badge.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/listening_motivation_card.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/listening_streak_card.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/no_plan_section.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/profile_app_bar.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/profile_loading_skeleton.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/rate_app_card.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/section_header.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/user_plan_list.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/weekly_insights_card.dart';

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
  int _currentStreak = 0;
  final GlobalKey _planSectionKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      context.read<ProfileBloc>().add(GetUserProfileEvent(uid: uid));
      context.read<ProfileBloc>().add(GetUserPlanEvent(uid: uid));
      context.read<ProfileBloc>().add(GetUserProgressEvent());
      context.read<ProfileBloc>().add(GetUserCompletedEvent());
    }
    final streak = await ListeningStreakStore().getInfo();
    if (!mounted) return;
    setState(() {
      _streakRefreshKey++;
      _currentStreak = streak.currentStreak;
    });
  }

  int _weekCompletedCount(ProfileState state) {
    final list = state.userCompltedModel;
    if (list == null || list.isEmpty) return 0;
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final start = DateTime(weekStart.year, weekStart.month, weekStart.day);
    return list.where((e) {
      final at = e.updatedAt;
      if (at == null) return false;
      return !at.isBefore(start);
    }).length;
  }

  void _scrollToPlan() {
    final ctx = _planSectionKey.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      alignment: 0.1,
    );
  }

  void _openInProgress(ProfileState state) {
    _showBottomSheet(
      InProgressScreen(
        onSelectNew: (e, d) => _onEpisodeSelected(
          e,
          Duration(milliseconds: d),
          state.episodes ?? [],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.locale;

    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: RefreshIndicator(
        onRefresh: () async => refresh(),
        backgroundColor: HomePageTheme.surface,
        color: AppColors.primary2,
        child: Scaffold(
          backgroundColor: HomePageTheme.canvas,
          body: SafeArea(
            bottom: false,
            child: BlocBuilder<ProfileBloc, ProfileState>(
              builder: (context, state) {
                final bool isInitialLoading =
                    (state.profileState == RequestState.loading &&
                        state.userModel == null) ||
                    (state.planState == RequestState.loading &&
                        state.userPlan == null);

                if (isInitialLoading) {
                  return const ProfileLoadingSkeleton();
                }

                if (state.userModel == null) {
                  return _buildErrorState(state);
                }

                final completedCount = state.userCompltedModel?.length ?? 0;
                final inProgressCount = state.userProgressModel?.length ?? 0;
                final planCount = state.userPlan?.length ?? 0;

                return CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    ProfileAppBar(
                      state: state,
                      onRefresh: refresh,
                      onFavouritesTap: widget.onOpenFavourites ?? () {},
                      onInProgressTap: () => _openInProgress(state),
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
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        16,
                        16,
                        ListenerBottomNavBar.clearance(
                              MediaQuery.paddingOf(context).bottom,
                            ) +
                            72,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          LevelBadge(state: state),
                          const SizedBox(height: 16),
                          const PremiumProfileCard(),
                          const SizedBox(height: 16),
                          ListeningMotivationCard(
                            completedCount: completedCount,
                            planCount: planCount,
                            inProgressCount: inProgressCount,
                            onContinue: inProgressCount > 0
                                ? () => _openInProgress(state)
                                : null,
                            onOpenPlan: planCount > 0 ? _scrollToPlan : null,
                          ),
                          const SizedBox(height: 16),
                          BlocBuilder<OfflineLibraryCubit, OfflineLibraryState>(
                            builder: (context, offline) {
                              return OfflineLibraryEntryCard(
                                count: offline.count,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => OfflineLibraryScreen(
                                        onSelectNew: widget.onSelectNew,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          ListeningStreakCard(key: ValueKey(_streakRefreshKey)),
                          const SizedBox(height: 16),
                          DailyListeningGoalCard(
                            completedEpisodes: state.userCompltedModel,
                            inProgressCount: inProgressCount,
                            onContinue: inProgressCount > 0
                                ? () => _openInProgress(state)
                                : null,
                          ),
                          const SizedBox(height: 16),
                          ChallengesSection(
                            completedEpisodes: completedCount,
                            weekCompleted: _weekCompletedCount(state),
                            currentStreak: _currentStreak,
                          ),
                          const SizedBox(height: 16),
                          WeeklyInsightsCard(
                            completedEpisodes: state.userCompltedModel,
                            inProgressCount: inProgressCount,
                            onContinueListening: inProgressCount > 0
                                ? () => _openInProgress(state)
                                : null,
                          ),
                          const SizedBox(height: 16),
                          InterestsSection(
                            categories:
                                state.userModel?.listeningCategories ?? [],
                          ),
                          const SizedBox(height: 16),
                          BecomeTalkerBanner(
                            categories:
                                state.userModel?.listeningCategories ?? [],
                          ),
                          const SizedBox(height: 16),
                          const RateAppCard(),
                          const SizedBox(height: 20),
                          KeyedSubtree(
                            key: _planSectionKey,
                            child: SectionHeader(
                              title: AppTexts.listeningPlan,
                              trailing: state.userPlan?.isNotEmpty == true
                                  ? '${state.userPlan!.length} ${AppTexts.items}'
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
                          ),
                          const SizedBox(height: 12),
                          (state.userPlan == null || state.userPlan!.isEmpty)
                              ? const NoPlanSection()
                              : UserPlanList(
                                  state: state,
                                  onEpisodeSelected: _onEpisodeSelected,
                                  onDeleteTap: (episode) =>
                                      _showDeleteConfirmDialog(
                                        context,
                                        episode,
                                      ),
                                ),
                        ]),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(ProfileState state) {
    final error = (state.error ?? '').toLowerCase();
    final isNetworkError =
        error.contains('socket') ||
        error.contains('network') ||
        error.contains('unavailable');

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.35,
          child: Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: HomePageTheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: HomePageTheme.hairline),
                boxShadow: HomePageTheme.cardShadow,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isNetworkError
                        ? Icons.wifi_off_rounded
                        : Icons.error_outline_rounded,
                    size: 48,
                    color: HomePageTheme.inkPrimary.withValues(alpha: 0.35),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isNetworkError
                        ? AppTexts.noInternet
                        : state.error ?? AppTexts.failedLoadProfile,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 20),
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
          ),
        ),
      ],
    );
  }

  void _showBottomSheet(Widget screen) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: HomePageTheme.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final height = MediaQuery.sizeOf(sheetContext).height;
        return SizedBox(
          height: height,
          child: BlocProvider.value(
            value: context.read<ProfileBloc>(),
            child: screen,
          ),
        );
      },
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
        .map((e) => e.copyWith(source: 'Plan'))
        .toList();
    final planEpisode = episode.copyWith(source: 'Plan');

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
                  episode?.uuid ?? '',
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
