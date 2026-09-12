import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/widgets/coach_points_card.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/core/widgets/nav_shape.dart';
import 'package:liste/screens/listener_flow/challenges/presentation/profile_challenge_card.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_cubit.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_state.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/pages/offline_library_screen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_top_listeners.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/completed_screen.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/in_progress_screen.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/create_plan.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/interests_section.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/level_badge.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/listening_streak_card.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/no_plan_section.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/premium_badges_card.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/profile_app_bar.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/profile_articles_sheet.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/profile_features_grid.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/profile_loading_skeleton.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/section_header.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/user_plan_list.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/articles_store.dart';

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
  int _articleCount = 0;
  final GlobalKey _planSectionKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> refresh({bool force = false}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      context.read<ProfileBloc>().add(
            LoadListenerProfileEvent(uid: uid, force: force),
          );
    }

    // Don't block the profile UI on article count.
    if (uid != null && uid.isNotEmpty) {
      unawaited(() async {
        var articleCount = 0;
        try {
          articleCount = (await ArticlesStore().fetchMine(uid)).length;
        } catch (_) {}
        if (!mounted) return;
        setState(() {
          _streakRefreshKey++;
          _articleCount = articleCount;
        });
      }());
    } else if (mounted) {
      setState(() => _streakRefreshKey++);
    }
  }

  Future<void> _openPlan() async {
    final state = context.read<ProfileBloc>().state;
    final plan = state.userPlan;
    if (plan == null || plan.isEmpty) {
      final created = await createPlan(
        context,
        _genresFrom(state.userModel?.listeningCategories ?? []),
      );
      if (created == true && mounted) await refresh();
      return;
    }
    await _scrollToPlan();
  }

  Future<void> _scrollToPlan() async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final target = _planSectionKey.currentContext;
    if (target != null && target.mounted) {
      await Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        alignment: 0.08,
      );
      return;
    }
    if (!_scrollController.hasClients) return;
    await _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  List<Genre> _genresFrom(List<String> names) {
    final genres = <Genre>{};
    for (final name in names) {
      for (final cat in ListeningCategory.values) {
        if (cat.name == name || cat.displayName == name) {
          genres.addAll(cat.genres);
          break;
        }
      }
    }
    return genres.toList();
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
        onRefresh: () async => refresh(force: true),
        backgroundColor: HomePageTheme.surface,
        color: AppColors.primary2,
        child: Scaffold(
          backgroundColor: HomePageTheme.canvas,
          body: SafeArea(
            bottom: false,
            child: BlocBuilder<ProfileBloc, ProfileState>(
              builder: (context, state) {
                if (state.userModel == null) {
                  if (state.profileState == RequestState.error) {
                    return _buildErrorState(state);
                  }
                  return const ProfileLoadingSkeleton();
                }

                final categories = state.userModel?.listeningCategories ?? [];

                return CustomScrollView(
                  controller: _scrollController,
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
                          PremiumBadgesFromStreak(
                            completedEpisodes:
                                state.userCompltedModel?.length ?? 0,
                          ),
                          const SizedBox(height: 16),
                          const CoachPointsCard(),
                          const SizedBox(height: 16),
                          const ProfileChallengeCard(),
                          const SizedBox(height: 16),
                          BlocBuilder<OfflineLibraryCubit, OfflineLibraryState>(
                            builder: (context, offline) {
                              return ProfileFeaturesGrid(
                                offlineCount: offline.count,
                                articleCount: _articleCount,
                                categories: categories,
                                onOpenDownloads: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => OfflineLibraryScreen(
                                        onSelectNew: widget.onSelectNew,
                                      ),
                                    ),
                                  );
                                },
                                onOpenArticles: () async {
                                  await showProfileArticlesSheet(context);
                                  if (!mounted) return;
                                  refresh();
                                },
                                onOpenPlan: _openPlan,
                                onPlay: widget.onSelectNew,
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          ListeningStreakCard(key: ValueKey(_streakRefreshKey)),
                          const SizedBox(height: 16),
                          const HomeTopListeners(padding: EdgeInsets.zero),
                          const SizedBox(height: 20),
                          InterestsSection(categories: categories),
                          const SizedBox(height: 20),
                          KeyedSubtree(
                            key: _planSectionKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SectionHeader(
                                  title: AppTexts.listeningPlan,
                                  trailing: state.userPlan?.isNotEmpty == true
                                      ? '${state.userPlan!.length} ${AppTexts.items}'
                                      : AppTexts.createPlan,
                                  trailingIcon: state.userPlan?.isNotEmpty == true
                                      ? Icons.play_circle_fill_rounded
                                      : Icons.add_rounded,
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
                                      : _openPlan,
                                ),
                                const SizedBox(height: 12),
                                if (state.planState == RequestState.loading &&
                                    state.userPlan == null)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 24),
                                    child: Center(
                                      child: SizedBox(
                                        width: 28,
                                        height: 28,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                        ),
                                      ),
                                    ),
                                  )
                                else if (state.userPlan == null ||
                                    state.userPlan!.isEmpty)
                                  NoPlanSection(onCreate: _openPlan)
                                else
                                  UserPlanList(
                                    state: state,
                                    onEpisodeSelected: _onEpisodeSelected,
                                    onDeleteTap: (episode) =>
                                        _showDeleteConfirmDialog(
                                      context,
                                      episode,
                                    ),
                                  ),
                              ],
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
