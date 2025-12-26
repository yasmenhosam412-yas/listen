import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/errors/errors_handle.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/completed_screen.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/in_progress_screen.dart';
import '../../../../../core/utils/bloc_enum.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../../data/models/user_plan.dart';
import '../widgets/create_plan.dart';

class ListenerProfilePage extends StatefulWidget {
  final Function(EpisodeModel episode, Duration duration) onSelectNew;

  const ListenerProfilePage({super.key, required this.onSelectNew});

  @override
  State<ListenerProfilePage> createState() => _ListenerProfilePageState();
}

class _ListenerProfilePageState extends State<ListenerProfilePage>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;

  final Set<String> _completedPodcasts = {};

  @override
  void initState() {
    super.initState();

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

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
    return RefreshIndicator(
      onRefresh: () async {
        refresh();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: BlocBuilder<ProfileBloc, ProfileState>(
          builder: (context, state) {
            // Only show full-screen loading if data is missing
            final bool isInitialLoading = 
                (state.profileState == RequestState.loading && state.userModel == null) ||
                (state.planState == RequestState.loading && state.userPlan == null) ||
                (state.progressState == RequestState.loading && state.userProgressModel == null);

            if (isInitialLoading) {
              return Center(
                child: Text(
                  AppTexts.please_wait,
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
                                    AppTexts.listening_plan,
                                    style: AppTextStyles.font16Black.copyWith(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () async {
                                    await createPlan(context, Genre.values);
                                  },
                                  icon: Icon(
                                    Icons.edit,
                                    color: AppColors.primary2,
                                  ),
                                ),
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
      padding: const EdgeInsets.only(bottom: 30, top: 60),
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
          ClipOval(
            child: CachedNetworkImage(
              imageUrl: profile.image ?? '',
              height: 110,
              width: 110,
              fit: BoxFit.cover,
              placeholder: (context, url) =>
                  Container(color: Colors.grey.shade300),
              errorWidget: (context, url, error) =>
                  const Icon(Icons.person, size: 50, color: Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            profile.username ?? 'User',
            style: AppTextStyles.font16White.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            profile.type ?? '',
            style: AppTextStyles.font16White.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            (profile.listeningCategories as List<dynamic>?)?.join(' , ') ?? '',
            style: AppTextStyles.font16White.copyWith(fontSize: 13),
            textAlign: TextAlign.center,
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
                AppTexts.in_progress,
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
                            lastProgress ??
                                Duration.zero,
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
                            lastProgress ??
                                Duration.zero,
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
          CustomElevatedButton(
            text: "Logout",
            onPressed: () {
              context.go(Routes.login);
              FirebaseAuth.instance.signOut();
            },
            backgroundColor: Colors.white,
            borderRadius: 12,
            textColor: AppColors.primary,
          ),
          SizedBox(height: AppPadding.medium),
          CustomElevatedButton(
            text: "Delete Account",
            onPressed: () async {
              final shouldDelete = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: Colors.white,
                  title: Text(
                    'Confirm Deletion',
                    style: AppTextStyles.font16Black,
                  ),
                  content: Text(
                    'Are you sure you want to delete your account? This action cannot be undone.',
                    style: AppTextStyles.font14Black,
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text('Cancel', style: AppTextStyles.font14Black),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(
                        'Delete',
                        style: TextStyle(color: AppColors.primary2),
                      ),
                    ),
                  ],
                ),
              );

              if (shouldDelete != true) return;

              final user = FirebaseAuth.instance.currentUser;
              if (user == null) return;

              try {
                await user.delete();
                context.go(Routes.login);
              } on FirebaseAuthException catch (e) {
                if (e.code == 'requires-recent-login') {
                  final credentials = await showDialog<Map<String, String>>(
                    context: context,
                    builder: (context) {
                      final emailController = TextEditingController(
                        text: user.email,
                      );
                      final passwordController = TextEditingController();
                      return AlertDialog(
                        backgroundColor: Colors.white,
                        title: Text('Re-login Required'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Please re-enter your credentials to delete your account.',
                            ),
                            SizedBox(height: AppPadding.small),
                            CustomTextField(controller: emailController),
                            SizedBox(height: AppPadding.small),
                            CustomTextField(
                              controller: passwordController,
                              obscureText: true,
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(null),
                            child: Text(
                              'Cancel',
                              style: AppTextStyles.font14Black,
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop({
                              'email': emailController.text,
                              'password': passwordController.text,
                            }),
                            child: Text(
                              'Login',
                              style: AppTextStyles.font14Black,
                            ),
                          ),
                        ],
                      );
                    },
                  );

                  if (credentials == null) return;
                  try {
                    final credential = EmailAuthProvider.credential(
                      email: credentials['email']!,
                      password: credentials['password']!,
                    );
                    await user.reauthenticateWithCredential(credential);

                    await user.delete();
                    context.go(Routes.login);
                  } catch (e) {
                    Toasts.displayToast(
                      ErrorsHandle.getErrorMessage(context, e.toString()),
                    );
                  }
                } else {
                  print('Error deleting account: ${e.message}');
                }
              } catch (e) {
                print('Unexpected error: $e');
              }
            },
            backgroundColor: Colors.white,
            borderRadius: 12,
            textColor: AppColors.primary,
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
            AppTexts.no_plans_yet,
            style: AppTextStyles.font14Black.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 10),
          CustomElevatedButton(
            text: AppTexts.create_plan,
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
                final uid = FirebaseAuth.instance.currentUser?.uid;
                if (uid != null) {
                  context.read<ProfileBloc>().add(GetUserPlanEvent(uid: uid));
                }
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
    final target = _getPlanTarget(plan);
    final progress = (plan.selectedPodcasts.length / target).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
                "Your Plan",
                style: AppTextStyles.font16Black.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                "${_goalLabel(plan.goalType)} ($target podcasts)",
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
            "Selected Podcasts",
            style: AppTextStyles.font16Black.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            height: 160,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: plan.selectedPodcasts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final podcast = plan.selectedPodcasts[index];
                final isCompleted = _completedPodcasts.contains(podcast.uuid);

                return GestureDetector(
                  onTap: () async {
                    final cache = PodcastProgressStore();
                    final lastProgress = await cache.getProgress(podcast.uuid);
                    widget.onSelectNew(podcast, lastProgress ?? Duration.zero);
                  },
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.grey.shade300,
                            width: 2,
                          ),
                        ),
                        child: ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: podcast.imageUrl ?? '',
                            width: 70,
                            height: 70,
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                Container(color: Colors.grey.shade200),
                            errorWidget: (_, __, ___) =>
                                const Icon(Icons.mic, color: Colors.grey),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      Checkbox(
                        activeColor: AppColors.primary2,
                        value: isCompleted,
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _completedPodcasts.add(podcast.uuid);
                            } else {
                              _completedPodcasts.remove(podcast.uuid);
                            }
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

  int _getPlanTarget(UserPlan plan) {
    switch (plan.goalType) {
      case GoalType.daily:
        return plan.daily;
      case GoalType.weekly:
        return plan.weekly;
      case GoalType.monthly:
        return plan.monthly;
      case GoalType.yearly:
        return plan.yearly;
    }
  }

  String _goalLabel(GoalType type) {
    switch (type) {
      case GoalType.daily:
        return "Daily Goal";
      case GoalType.weekly:
        return "Weekly Goal";
      case GoalType.monthly:
        return "Monthly Goal";
      case GoalType.yearly:
        return "Yearly Goal";
    }
  }

  Widget _buildPlanItem(String icon, String title, int value) {
    return Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 20)),
        const SizedBox(height: 4),
        Text(
          "$title\n$value",
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          textAlign: TextAlign.center,
        ),
      ],
    );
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
