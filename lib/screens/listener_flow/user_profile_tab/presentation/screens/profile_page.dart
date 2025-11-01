import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/completed_screen.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/in_progress_screen.dart';
import '../../../../../core/utils/bloc_enum.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../widgets/create_plan.dart';

class ListenerProfilePage extends StatefulWidget {
  final Function(EpisodeModel episode, int duration) onSelectNew;

  const ListenerProfilePage({super.key, required this.onSelectNew});

  @override
  State<ListenerProfilePage> createState() => _ListenerProfilePageState();
}

class _ListenerProfilePageState extends State<ListenerProfilePage>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;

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
            if (state.profileState == RequestState.loading ||
                state.planState == RequestState.loading ||
                state.progressState == RequestState.loading) {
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
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                AppTexts.listening_plan,
                                style: AppTextStyles.font16Black.copyWith(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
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
                        onSelectNew: (episode, duration) {
                          widget.onSelectNew(episode, duration);
                        },
                      ),
                    ),
                  );
                },
              ),
              Container(width: 1, height: 25, color: Colors.white54),
              _buildStat(
                AppTexts.completed,
                context
                    .watch<ProfileBloc>()
                    .state
                    .userCompltedModel!
                    .length
                    .toString(),
                () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => BlocProvider.value(
                      value: context.read<ProfileBloc>(),
                      child: CompletedScreen(
                        onSelectNew: (episode, duration) {
                          widget.onSelectNew(episode, duration);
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
          Text(
            "Your Plan",
            style: AppTextStyles.font16Black.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildPlanItem("🎧", AppTexts.daily, plan.daily ?? 0),
              _buildPlanItem("📆", AppTexts.weekly, plan.weekly ?? 0),
              _buildPlanItem("📅", AppTexts.monthly, plan.monthly ?? 0),
              _buildPlanItem("🗓️", AppTexts.yearly, plan.yearly ?? 0),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            "Selected Podcasts",
            style: AppTextStyles.font16Black.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 140,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: plan.selectedPodcasts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final podcast = plan.selectedPodcasts[index];
                return GestureDetector(
                  onTap: () => widget.onSelectNew(podcast, 0),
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
                            placeholder: (context, url) =>
                                Container(color: Colors.grey.shade200),
                            errorWidget: (context, url, error) =>
                                const Icon(Icons.mic, color: Colors.grey),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: 80,
                        child: Text(
                          podcast.title ?? '',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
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
