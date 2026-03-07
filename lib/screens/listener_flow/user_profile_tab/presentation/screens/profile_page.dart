import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/completed_screen.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/in_progress_screen.dart';
import 'package:lottie/lottie.dart';
import '../../../../../core/utils/app_images.dart';
import '../../../../../core/utils/bloc_enum.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../../data/models/user_plan.dart';
import '../widgets/create_plan.dart';

class ListenerProfilePage extends StatefulWidget {
  final Function(EpisodeModel episode, Duration duration,List<EpisodeModel> episodes) onSelectNew;

  const ListenerProfilePage({super.key, required this.onSelectNew});

  @override
  State<ListenerProfilePage> createState() => _ListenerProfilePageState();
}

class _ListenerProfilePageState extends State<ListenerProfilePage>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  bool _dialogShown = false;
  bool _isManuallyTriggered = false;

  @override
  void initState() {
    super.initState();

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      context.read<ProfileBloc>().add(GetUserProfileEvent(uid: uid));
      context.read<ProfileBloc>().add(GetUserPlanEvent(uid: uid));
      context.read<ProfileBloc>().add(GetUserProgressEvent());
      context.read<ProfileBloc>().add(GetUserCompletedEvent());
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.locale;
    return RefreshIndicator(
      onRefresh: () async {
        refresh();
      },
      backgroundColor: Colors.white,
      color: AppColors.primary2,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: BlocBuilder<ProfileBloc, ProfileState>(
          builder: (context, state) {
            final bool isInitialLoading =
                (state.profileState == RequestState.loading &&
                    state.userModel == null) ||
                (state.planState == RequestState.loading &&
                    state.userPlan == null) ||
                (state.progressState == RequestState.loading &&
                    state.userProgressModel == null);

            if (isInitialLoading) {
              return Center(
                child: Text(
                  AppTexts.pleaseWait,
                  style: AppTextStyles.font16Black,
                ),
              );
            }

            if (state.userModel == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                    state.error ??
                        "Failed to load profile. Please try again later.",
                    style: AppTextStyles.font16Black,
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            return Stack(
              children: [
                SingleChildScrollView(
                  physics: AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 120),
                  child: Column(
                    children: [
                      _buildProfileHeader(context, state),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    AppTexts.listeningPlan,
                                    style: AppTextStyles.font16Black.copyWith(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                (state.userPlan?.selectedPodcasts.isNotEmpty ??
                                        false)
                                    ? IconButton(
                                        onPressed: () async {
                                          final result = await createPlan(
                                            context,
                                            Genre.values,
                                          );
                                          if (result == true && mounted) {
                                            refresh();
                                          }
                                        },
                                        icon: Icon(
                                          Icons.edit,
                                          color: AppColors.primary2,
                                        ),
                                      )
                                    : SizedBox.shrink(),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (state.userPlan?.selectedPodcasts.isEmpty ??
                                true)
                              _buildNoPlanSection(state.userModel!)
                            else
                              _buildUserPlan(context, state),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context, ProfileState state) {
    final profile = state.userModel!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(bottom: 15, top: 30),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary2, AppColors.primary],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        children: [
          Align(
            alignment: AlignmentGeometry.centerRight,
            child: IconButton(
              onPressed: () async {
                await context.pushNamed(
                  Routes.settings,
                  extra: state.userModel,
                );
                if (mounted) {
                  final uid = FirebaseAuth.instance.currentUser?.uid;
                  if (uid != null) {
                    if (!context.mounted) return;
                    context.read<ProfileBloc>().add(
                      GetUserProfileEvent(uid: uid),
                    );
                  }
                }
              },
              icon: Icon(Icons.settings, color: Colors.white),
            ),
          ),
          Align(
            alignment: AlignmentGeometry.centerRight,
            child: IconButton(
              onPressed: () async {
                if (context.locale.languageCode == "ar") {
                  context.setLocale(Locale("en"));
                } else {
                  context.setLocale(Locale("ar"));
                }
              },
              icon: Icon(Icons.language, color: Colors.white),
            ),
          ),
          ClipOval(
            child: CachedNetworkImage(
              imageUrl: profile.image,
              height: 100,
              width: 100,
              fit: BoxFit.cover,
              placeholder: (context, url) =>
                  Container(color: Colors.grey.shade300),
              errorWidget: (context, url, error) => CircleAvatar(
                backgroundColor: Colors.white,
                child: const Icon(
                  Icons.person,
                  size: 50,
                  color: AppColors.primary2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              profile.username,
              style: AppTextStyles.font16White.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            profile.type,
            style: AppTextStyles.font16White.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Text(
              (profile.listeningCategories as List<dynamic>?)
                      ?.map((e) => e.toString())
                      .take(5)
                      .join(' , ') ??
                  '',
              style: AppTextStyles.font16White.copyWith(fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildStat(
                AppTexts.favourites,
                context.watch<FavBloc>().state.favListUUIDS.length.toString(),
                () {},
              ),
              Container(width: 1, height: 25, color: Colors.white54),
              _buildStat(
                AppTexts.inProgress,
                state.userProgressModel?.length.toString() ?? "0",
                () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => BlocProvider.value(
                      value: context.read<ProfileBloc>(),
                      child: InProgressScreen(
                        onSelectNew: (episode, duration) async {
                          final cache = PodcastProgressStore();
                          final lastProgress = await cache.getProgress(
                            episode.uuid,
                          );
                          widget.onSelectNew(
                            episode,
                            lastProgress ?? Duration.zero,
                            state.episodes ?? [],
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
              Container(width: 1, height: 25, color: Colors.white54),
              _buildStat(
                AppTexts.completed,
                (state.userCompltedModel?.length ?? 0).toString(),
                () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => BlocProvider.value(
                      value: context.read<ProfileBloc>(),
                      child: CompletedScreen(
                        onSelectNew: (episode, duration) async {
                          final cache = PodcastProgressStore();
                          final lastProgress = await cache.getProgress(
                            episode.uuid,
                          );
                          widget.onSelectNew(
                            episode,
                            lastProgress ?? Duration.zero,
                            state.episodes ?? []
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildStatesLine(context, state),
        ],
      ),
    );
  }

  Widget _buildStatesLine(BuildContext context, ProfileState state) {
    final favCount = context.watch<FavBloc>().state.favListUUIDS.length;
    final inProgressCount = state.userProgressModel?.length ?? 0;
    final completedCount = state.userCompltedModel?.length ?? 0;
    final total = favCount + inProgressCount + completedCount;

    if (total == 0) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 10,
              width: double.infinity,
              child: Row(
                children: [
                  if (favCount > 0)
                    Expanded(
                      flex: favCount,
                      child: Container(color: AppColors.redBlood),
                    ),
                  if (inProgressCount > 0)
                    Expanded(
                      flex: inProgressCount,
                      child: Container(color: AppColors.amber),
                    ),
                  if (completedCount > 0)
                    Expanded(
                      flex: completedCount,
                      child: Container(color: Colors.greenAccent),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "${AppTexts.totalActivty}: $total",
            style: AppTextStyles.font16White.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildNoPlanSection(dynamic profile) {
    return Container(
      height: 150,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            AppTexts.noPlansYet,
            style: AppTextStyles.font14Black.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 10),
          CustomElevatedButton(
            text: AppTexts.createPlan,
            onPressed: () async {
              final List<Genre> genreList = [
                for (final catString in profile.listeningCategories ?? [])
                  Genre.values.firstWhere(
                    (e) => e.name == catString,
                    orElse: () => Genre.PODCASTSERIES_ARTS,
                  ),
              ];

              final result = await createPlan(context, genreList);

              if (result == true && mounted) {
                refresh();
              }
            },
            backgroundColor: AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildUserPlan(BuildContext context, ProfileState state) {
    final plan = state.userPlan!;
    final totalPodcasts = plan.selectedPodcasts.length;
    final completedCount = plan.selectedPodcasts
        .where((p) => p.isSelected)
        .length;
    final progress = totalPodcasts > 0
        ? (completedCount / totalPodcasts).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppTexts.youPlan,
                style: AppTextStyles.font16Black.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                "${_goalLabel(plan.goalType)} ($totalPodcasts ${AppTexts.podcasts})",
                style: AppTextStyles.font14Black,
              ),
            ],
          ),
          const SizedBox(height: 12),

          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.grey.shade200,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),

          Text(
            AppTexts.selectedPodcasts,
            style: AppTextStyles.font16Black.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.25,
            child: ListView.separated(
              padding: EdgeInsets.all(AppPadding.small),
              scrollDirection: Axis.horizontal,
              itemCount: totalPodcasts,
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemBuilder: (context, index) {
                final selected = plan.selectedPodcasts[index];

                return GestureDetector(
                  onTap: () async {
                    final cache = PodcastProgressStore();
                    final progress = await cache.getProgress(
                      selected.episode.uuid,
                    );
                    widget.onSelectNew(
                      selected.episode,
                      progress ?? Duration.zero,
                      state.episodes ?? []
                    );
                  },
                  child: Column(
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 74,
                            height: 74,
                            child: CircularProgressIndicator(
                              value: selected.isSelected ? 1.0 : 0.0,
                              strokeWidth: 3,
                              backgroundColor: Colors.grey.shade200,
                              color: AppColors.primary2,
                            ),
                          ),
                          ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: selected.episode.imageUrl,
                              width: 70,
                              height: 70,
                              fit: BoxFit.cover,
                              placeholder: (_, __) =>
                                  Container(color: Colors.grey.shade200),
                              errorWidget: (_, __, ___) =>
                                  const Icon(Icons.mic, color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                      BlocConsumer<ProfileBloc, ProfileState>(
                        listener: (context, state) {
                          if (_isManuallyTriggered && !_dialogShown &&
                              state.episodes?.isNotEmpty == true) {
                            _dialogShown = true;
                            _isManuallyTriggered = false;
                            showEpisodesDialog(context, state.episodes ?? []);
                          }

                          if (state.error?.isNotEmpty == true) {
                            Fluttertoast.showToast(msg: state.error!);
                            _isManuallyTriggered = false;
                          }
                        },
                        builder: (context, state) {
                          return TextButton(
                            onPressed:
                                (state.episodesState == RequestState.loading)
                                ? null
                                : () {
                                    _dialogShown = false;
                                    _isManuallyTriggered = true;
                                    context.read<ProfileBloc>().add(
                                      GetPodcastEpisodeByUuid(
                                        selected.episode.uuid,
                                      ),
                                    );
                                  },
                            child: Text(
                              (state.episodesState == RequestState.loading)
                                  ? AppTexts.pleaseWait
                                  : AppTexts.allEpisodes2,
                              style: AppTextStyles.font16Black.copyWith(
                                fontSize: 14,
                              ),
                            ),
                          );
                        },
                      ),
                      Checkbox(
                        value: selected.isSelected,
                        activeColor: AppColors.primary,
                        onChanged: (value) {
                          setState(() {
                            final updatedEpisode = SelectedEpisode(
                              episode: selected.episode,
                              isSelected: !selected.isSelected,
                            );
                            plan.selectedPodcasts[index] = updatedEpisode;
                            context.read<ProfileBloc>().add(
                              EditUserPlanEvent(
                                FirebaseAuth.instance.currentUser!.uid,
                                UserPlan(
                                  daily: plan.daily,
                                  weekly: plan.weekly,
                                  monthly: plan.monthly,
                                  yearly: plan.yearly,
                                  goalType: plan.goalType,
                                  selectedPodcasts: plan.selectedPodcasts,
                                ),
                              ),
                            );
                          });
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _goalLabel(GoalType type) {
    switch (type) {
      case GoalType.daily:
        return AppTexts.dailyGoal;
      case GoalType.weekly:
        return AppTexts.weeklyGoal;
      case GoalType.monthly:
        return AppTexts.monthlyGoal;
      case GoalType.yearly:
        return AppTexts.yearlyGoal;
    }
  }

  Widget _buildStat(String label, String value, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: AppTextStyles.font16White.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTextStyles.font16White.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  void showEpisodesDialog(
    BuildContext context,
    List<EpisodeModel> allEpisodes,
  ) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 40,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppTexts.allEpisodes2,
                        style: AppTextStyles.font14Black.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                          color: Colors.black87,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.black54),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                Container(height: 1, color: Colors.grey[300]),
                SizedBox(
                  width: double.maxFinite,
                  height: 380,
                  child: GridView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: allEpisodes.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.82,
                        ),
                    itemBuilder: (context, index) {
                      final episode = allEpisodes[index];
                      final hasTitle = episode.title.trim().isNotEmpty;

                      return GestureDetector(
                        onTap: () async {
                          final cache = PodcastProgressStore();
                          final progress = await cache.getProgress(
                            episode.uuid,
                          );
                          widget.onSelectNew(
                            episode,
                            progress ?? Duration.zero,
                            allEpisodes
                          );
                          if (!context.mounted) return;
                          Navigator.pop(context);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 6,
                                offset: const Offset(2, 2),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  flex: hasTitle ? 7 : 10,
                                  child: CachedNetworkImage(
                                    imageUrl: episode.imageUrl,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorWidget: (context, url, error) =>
                                        const Icon(
                                          Icons.broken_image,
                                          size: 40,
                                        ),
                                    placeholder: (context, url) => Center(
                                      child: Lottie.asset(AppImages.loading),
                                    ),
                                  ),
                                ),
                                if (hasTitle)
                                  Expanded(
                                    flex: 3,
                                    child: Container(
                                      color: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 6,
                                      ),
                                      child: Text(
                                        episode.title,
                                        style: AppTextStyles.font14Black
                                            .copyWith(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                              color: Colors.black87,
                                            ),
                                        maxLines: 2,
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 16, top: 8),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 12,
                      ),
                      elevation: 4,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      AppTexts.close,
                      style: AppTextStyles.font14Black.copyWith(
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void refresh() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      context.read<ProfileBloc>().add(GetUserProfileEvent(uid: uid));
      context.read<ProfileBloc>().add(GetUserPlanEvent(uid: uid));
      context.read<ProfileBloc>().add(GetUserProgressEvent());
      context.read<ProfileBloc>().add(GetUserCompletedEvent());
    }
  }
}
