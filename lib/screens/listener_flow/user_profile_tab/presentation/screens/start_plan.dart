import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:lottie/lottie.dart';

import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';

import '../../../../../core/utils/enums.dart';
import '../../../../../core/utils/bloc_enum.dart';

import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_state.dart';

import '../../data/models/user_plan.dart';
import '../controllers/profile_bloc.dart';
import '../controllers/profile_event.dart';
import '../controllers/profile_state.dart';

import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../../../user_home_tab/presentation/screens/widgets/grid_shimmer.dart';

import '../widgets/profile_podcast_grid.dart';

class StartPlan extends StatefulWidget {
  final int target;
  final GoalType goalType;
  final List<Genre> cats;

  const StartPlan({
    super.key,
    required this.target,
    required this.goalType,
    required this.cats,
  });

  @override
  State<StartPlan> createState() => _StartPlanState();
}

class _StartPlanState extends State<StartPlan> {
  final Set<EpisodeModel> selectedPodcasts = {};
  final ScrollController _scrollController = ScrollController();

  int currentPage = 1;
  final int limit = 10;
  bool isFetchingMore = false;
  bool hasMore = true;

  @override
  void initState() {
    super.initState();
    _fetchPodcasts(page: 1);

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 150 &&
          !isFetchingMore &&
          hasMore) {
        _loadMore();
      }
    });
  }

  void _fetchPodcasts({required int page}) {
    context.read<ProfileBloc>().add(
      GetPodcastByCategoriesEvent(
        lang: "ARABIC",
        cats: widget.cats,
        page: page,
        limit: limit,
      ),
    );
  }

  void _loadMore() {
    setState(() => isFetchingMore = true);
    currentPage++;
    _fetchPodcasts(page: currentPage);
  }

  void _togglePodcast(EpisodeModel podcast) {
    setState(() {
      if (selectedPodcasts.contains(podcast)) {
        selectedPodcasts.remove(podcast);
      } else if (selectedPodcasts.length < widget.target) {
        selectedPodcasts.add(podcast);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("You can select only ${widget.target} podcasts"),
          ),
        );
      }
    });
  }

  void _startPlan() {
    if (selectedPodcasts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select at least one podcast")),
      );
      return;
    }

    final uid = FirebaseAuth.instance.currentUser!.uid;

    final podcasts = selectedPodcasts
        .map((e) => SelectedEpisode(episode: e, isSelected: false))
        .toList();

    final userPlan = UserPlan(
      daily: widget.goalType == GoalType.daily ? widget.target : 0,
      weekly: widget.goalType == GoalType.weekly ? widget.target : 0,
      monthly: widget.goalType == GoalType.monthly ? widget.target : 0,
      yearly: widget.goalType == GoalType.yearly ? widget.target : 0,
      goalType: widget.goalType,
      selectedPodcasts: podcasts,
    );

    context.read<ProfileBloc>().add(SaveUserPlanEvent(userPlan, uid: uid));
  }

  String _goalTitle() {
    switch (widget.goalType) {
      case GoalType.daily:
        return "Daily Plan";
      case GoalType.weekly:
        return "Weekly Plan";
      case GoalType.monthly:
        return "Monthly Plan";
      case GoalType.yearly:
        return "Yearly Plan";
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProfileBloc, ProfileState>(
      listenWhen: (previous, current) =>
          previous.planState == RequestState.loading &&
          current.planState == RequestState.loaded,
      listener: (context, state) {
        context.go(
          Routes.listenerHome,
          extra: state.userModel?.listeningCategories,
        );
        Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  "${_goalTitle()} "
                  "(${selectedPodcasts.length}/${widget.target})",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              Expanded(
                child: BlocConsumer<ProfileBloc, ProfileState>(
                  listener: (context, state) {
                    if (state.podcasts != null &&
                        state.podcasts!.podcastSeries.length <
                            currentPage * limit) {
                      hasMore = false;
                    }

                    if (state.profileState != RequestState.loading) {
                      isFetchingMore = false;
                    }
                  },
                  builder: (context, state) {
                    if (state.profileState == RequestState.loading &&
                        state.podcasts == null) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: GridShimmer(),
                      );
                    }

                    if (state.profileState == RequestState.error) {
                      return Center(
                        child: Text(state.error ?? "Something went wrong"),
                      );
                    }

                    final podcasts =
                        state.podcasts?.podcastSeries
                            .where((p) => p.episodes.isNotEmpty)
                            .toList() ??
                        [];

                    return BlocBuilder<FavBloc, FavState>(
                      builder: (context, favState) {
                        final favUuids = favState.favListUUIDS ?? [];

                        return Column(
                          children: [
                            Expanded(
                              child: podcasts.isEmpty
                                  ? const Center(
                                      child: Text("No podcasts found"),
                                    )
                                  : ProfilePodcastGrid(
                                      podcasts: podcasts,
                                      onSelected: _togglePodcast,
                                      isPlaying: false,
                                      favoriteUuids: favUuids,
                                      scrollController: _scrollController,
                                      selectedPodcasts: selectedPodcasts,
                                    ),
                            ),

                            if (isFetchingMore)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                child: SizedBox(
                                  height: 80,
                                  child: Lottie.asset(AppImages.loading),
                                ),
                              ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(20),
                child: BlocBuilder<ProfileBloc, ProfileState>(
                  builder: (context, state) {
                    final isSaving = state.planState == RequestState.loading;
                    return SizedBox(
                      width: double.infinity,
                      child: CustomElevatedButton(
                        text: isSaving ? "Saving..." : AppTexts.start_plan,
                        backgroundColor: AppColors.primary,
                        onPressed: isSaving ? null : _startPlan,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
