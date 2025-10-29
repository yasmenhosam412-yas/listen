import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lottie/lottie.dart';
import '../../../../../../core/utils/app_images.dart';
import '../../../../../../core/utils/bloc_enum.dart';
import '../../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../../user_fav_tab/presentation/controller/fav_state.dart';
import '../../../data/models/popular_content_model.dart';
import '../../../data/models/search_responce.dart';
import '../../controller/home_bloc.dart';
import '../../controller/home_state.dart';
import 'grid_shimmer.dart';
import 'podcast_grid.dart';
import 'search_grid.dart';

class PodcastContent extends StatelessWidget {
  final TextEditingController searchController;
  final int currentPage;
  final Function(EpisodeModel) onSelected;
  final bool isLoadingMore;
  final bool isPlaying;
  final EpisodeModel? selectedPodcast;
  final List<String> favUUIDS;

  const PodcastContent({
    super.key,
    required this.searchController,
    required this.currentPage,
    required this.onSelected,
    required this.isLoadingMore,
    required this.isPlaying,
    required this.selectedPodcast,
    required this.favUUIDS,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        final isInitialLoading =
            state.popularRequestState == RequestState.loading &&
            currentPage == 1;

        if (isInitialLoading) return const GridShimmer();

        if (searchController.text.trim().isNotEmpty) {
          final searchResults = state.searchResult ?? <SearchEpisode>[];

          if (state.popularRequestState == RequestState.loading) {
            return const GridShimmer();
          }

          if (searchResults.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text("No results found"),
              ),
            );
          }

          return BlocBuilder<FavBloc, FavState>(
            builder: (context, favState) {
              final favUuids = favState.favListUUIDS ?? [];
              return SearchGrid(
                searchResults,
                onSelected: onSelected,
                isPlaying: isPlaying,
                podcastSelected: selectedPodcast,
                favoriteUuids: favUuids,
              );
            },
          );
        }

        final podcasts =
            state.popularContentModel?.podcastSeries
                .where((p) => p.episodes.isNotEmpty)
                .toList() ??
            [];

        if (podcasts.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text("No podcasts found"),
            ),
          );
        }

        return BlocBuilder<FavBloc, FavState>(
          builder: (context, favState) {
            final favUuids = favState.favListUUIDS ?? [];

            return Column(
              children: [
                PodcastGrid(
                  podcasts: podcasts,
                  onSelected: onSelected,
                  isPlaying: isPlaying,
                  favoriteUuids: favUuids,
                  podcastSelected: selectedPodcast,
                ),
                if (isLoadingMore)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    child: Center(child: Lottie.asset(AppImages.loading)),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
