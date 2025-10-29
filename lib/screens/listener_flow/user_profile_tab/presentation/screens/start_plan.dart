import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lottie/lottie.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_state.dart';
import '../controllers/profile_bloc.dart';
import '../controllers/profile_event.dart';
import '../controllers/profile_state.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/models/user_plan.dart';
import '../../../../../core/utils/enums.dart';
import '../../../../../core/utils/bloc_enum.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../../../user_home_tab/presentation/screens/widgets/grid_shimmer.dart';
import '../widgets/profile_podcast_grid.dart';

class StartPlan extends StatefulWidget {
  final int total;
  final int daily;
  final int weekly;
  final int monthly;
  final int yearly;
  final List<Genre> cats;

  const StartPlan({
    super.key,
    required this.total,
    required this.daily,
    required this.weekly,
    required this.monthly,
    required this.yearly,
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
              _scrollController.position.maxScrollExtent - 100 &&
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
      } else if (selectedPodcasts.length < widget.total) {
        selectedPodcasts.add(podcast);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("You have reached the maximum selection"),
          ),
        );
      }
    });
  }

  void _startPlan() {
    if (selectedPodcasts.isNotEmpty) {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      context.read<ProfileBloc>().add(
        SaveUserPlanEvent(
          UserPlan(
            daily: widget.daily,
            weekly: widget.weekly,
            monthly: widget.monthly,
            yearly: widget.yearly,
            selectedPodcasts: selectedPodcasts.toList(),
          ),
          uid: uid,
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select at least one podcast")),
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                "${AppTexts.start_plan} (${selectedPodcasts.length}/${widget.total})",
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
                      (state.podcasts!.podcastSeries.length <
                          currentPage * limit)) {
                    hasMore = false;
                  }
                  if (state.profileState != RequestState.loading) {
                    setState(() => isFetchingMore = false);
                  }
                },
                builder: (context, state) {
                  if (state.profileState == RequestState.loading &&
                      state.podcasts == null) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.0),
                      child: GridShimmer(),
                    );
                  } else if (state.profileState == RequestState.error) {
                    return Center(child: Text(state.error ?? "Error"));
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
                                ? const Center(child: Text("No podcasts found"))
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
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              child: SizedBox(
                                height: 100,
                                child: Center(
                                  child: Lottie.asset(AppImages.loading),
                                ),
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
              padding: const EdgeInsets.all(20.0),
              child: SizedBox(
                width: double.infinity,
                child: CustomElevatedButton(
                  text: AppTexts.start_plan,
                  onPressed: _startPlan,
                  backgroundColor: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
