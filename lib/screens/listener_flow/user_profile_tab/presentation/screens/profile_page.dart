import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import '../../../../../core/utils/bloc_enum.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../widgets/create_plan.dart';

class ListenerProfilePage extends StatefulWidget {
  final Function(
    EpisodeModel episode,
    Duration duration,
    List<EpisodeModel> episodes,
  )
  onSelectNew;

  const ListenerProfilePage({super.key, required this.onSelectNew});

  @override
  State<ListenerProfilePage> createState() => _ListenerProfilePageState();
}

class _ListenerProfilePageState extends State<ListenerProfilePage> {
  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      context.read<ProfileBloc>().add(GetUserProfileEvent(uid: uid));
      context.read<ProfileBloc>().add(GetUserPlanEvent(uid: uid));
      context.read<ProfileBloc>().add(GetUserProgressEvent());
      context.read<ProfileBloc>().add(GetUserCompletedEvent());
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    state.userPlan == null);

            if (isInitialLoading) {
              return const Center(child: CircularProgressIndicator());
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

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  _buildProfileHeader(context, state),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppTexts.listeningPlan,
                          style: AppTextStyles.font16Black.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: AppPadding.small,),
                        (state.userPlan == null || state.userPlan!.isEmpty)
                            ? _buildNoPlanSection(state.userModel!)
                            : _buildUserPlanList(context, state),
                      ],
                    ),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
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
      padding: const EdgeInsets.only(bottom: 25, top: 40),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary2, AppColors.primary],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(35),
          bottomRight: Radius.circular(35),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                onPressed: () => context.setLocale(
                  context.locale.languageCode == "ar"
                      ? const Locale("en")
                      : const Locale("ar"),
                ),
                icon: const Icon(Icons.language, color: Colors.white),
              ),
              IconButton(
                onPressed: () async {
                  await context.pushNamed(
                    Routes.settings,
                    extra: state.userModel,
                  );
                  if (mounted) refresh();
                },
                icon: const Icon(Icons.settings, color: Colors.white),
              ),
            ],
          ),
          ClipOval(
            child: CachedNetworkImage(
              imageUrl: profile.image,
              height: 100,
              width: 100,
              fit: BoxFit.cover,
              placeholder: (context, url) =>
                  Container(color: Colors.grey.shade300),
              errorWidget: (context, url, error) => const CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(Icons.person, size: 50, color: AppColors.primary2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            profile.username,
            style: AppTextStyles.font16White.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            profile.type,
            style: AppTextStyles.font16White.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStat(
                AppTexts.favourites,
                context.watch<FavBloc>().state.favListUUIDS.length.toString(),
                () {},
              ),
              _buildStat(
                AppTexts.inProgress,
                (state.userProgressModel?.length ?? 0).toString(),
                () {
                  _showBottomSheet(
                    InProgressScreen(
                      onSelectNew: (e, d) => _onEpisodeSelected(
                        e,
                        Duration(milliseconds: d),
                        state.episodes ?? [],
                      ),
                    ),
                  );
                },
              ),
              _buildStat(
                AppTexts.completed,
                (state.userCompltedModel?.length ?? 0).toString(),
                () {
                  _showBottomSheet(
                    CompletedScreen(
                      onSelectNew: (e, d) => _onEpisodeSelected(
                        e,
                        Duration(milliseconds: d),
                        state.episodes ?? [],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showBottomSheet(Widget screen) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (_) =>
          BlocProvider.value(value: context.read<ProfileBloc>(), child: screen),
    );
  }

  Future<void> _onEpisodeSelected(
    EpisodeModel episode,
    Duration duration,
    List<EpisodeModel> episodes,
  ) async {
    final cache = PodcastProgressStore();
    final lastProgress = await cache.getProgress(episode.uuid);
    widget.onSelectNew(episode, lastProgress ?? duration, episodes);
  }

  Widget _buildStat(String label, String value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Text(
            value,
            style: AppTextStyles.font16White.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: AppTextStyles.font16White.copyWith(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildNoPlanSection(dynamic profile) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Icon(Icons.assignment_outlined, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          Text(
            AppTexts.noPlansYet,
            style: AppTextStyles.font14Black.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          // CustomElevatedButton(
          //   text: AppTexts.createPlan,
          //   onPressed: () async {
          //     final genres =
          //         (profile.listeningCategories as List<dynamic>?)
          //             ?.map(
          //               (c) => Genre.values.firstWhere(
          //                 (e) => e.name == c,
          //                 orElse: () => Genre.PODCASTSERIES_ARTS,
          //               ),
          //             )
          //             .toList() ??
          //         [];
          //     if (await createPlan(context, genres) == true) refresh();
          //   },
          //   backgroundColor: AppColors.primary,
          // ),
        ],
      ),
    );
  }

  Widget _buildUserPlanList(BuildContext context, ProfileState state) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: state.userPlan!.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final episode = state.userPlan![index];
        return Container(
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
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: CachedNetworkImage(
                imageUrl: episode.imageUrl,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => const Icon(Icons.mic),
              ),
            ),
            title: Text(
              episode.title.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' '),
              style: AppTextStyles.font16Black.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      backgroundColor: Colors.white,
                      title: Text("Delete"),
                      content: Text("Are You Sure You Want To Delete This Episode?"),
                      actions: [
                        CustomElevatedButton(
                          backgroundColor: AppColors.primary2,
                          text: "Cancel",
                          onPressed: () {
                            Navigator.pop(context);
                          },
                        ),
                        CustomElevatedButton(
                          backgroundColor: AppColors.primary2,
                          text: "Yes",
                          onPressed: () {
                            context.read<ProfileBloc>().add(
                              DeleteEvent(
                                episode.uuid,
                                FirebaseAuth.instance.currentUser!.uid,
                              ),
                            );
                            Navigator.pop(context);
                          },
                        ),

                      ],
                    );
                  },
                );
              },
              child: Icon(Icons.delete, color: AppColors.redBlood, size: 30),
            ),
            onTap: () =>
                _onEpisodeSelected(episode, Duration.zero, state.userPlan!),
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
