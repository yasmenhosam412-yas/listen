import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../../user_fav_tab/presentation/controller/fav_event.dart';
import '../../../data/models/popular_content_model.dart';
import '../../../data/models/search_responce.dart';
import '../podcast_item.dart';
import '../../controller/home_bloc.dart';
import '../../controller/home_state.dart';

class SearchGrid extends StatelessWidget {
  final List<SearchEpisode> searchResults;
  final void Function(EpisodeModel episode, List<EpisodeModel> queueEpisodes)
      onSelected;
  final bool isPlaying;
  final EpisodeModel? podcastSelected;
  final List<String> favoriteUuids;
  final PodcastSeriesModel podcastSeriesModel;

  const SearchGrid(
    this.searchResults, {
    super.key,
    required this.onSelected,
    required this.isPlaying,
    required this.podcastSelected,
    required this.favoriteUuids, required this.podcastSeriesModel,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        return GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: searchResults.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.72,
          ),
          itemBuilder: (context, index) {
            final episode = searchResults[index];

            final episodeModel = EpisodeModel(
              uuid: episode.uuid,
              title: episode.name,
              description: episode.description,
              mediaUrl: episode.audioUrl,
              imageUrl: episode.imageUrl,
            );

            favoriteUuids.contains(episode.uuid);

            return GestureDetector(
              onDoubleTap: () {
                context.read<FavBloc>().add(
                  ToggleFavEvent(
                    episode: episodeModel,
                    podcastSerisec: episode.podcastSeries.isNotEmpty
                        ? episode.podcastSeries.first.episodes
                        : [],
                  ),
                );
              },
              child: PodcastGridItem(
                podcast: episodeModel,
                allEpisodes: episode.podcastSeries.isNotEmpty
                    ? episode.podcastSeries.first.episodes
                    : [],
                onSelected: onSelected,
                podcastSelected: podcastSelected,
                favUUIDS: favoriteUuids, podcastSeriesModel:podcastSeriesModel
              ),
            );
          },
        );
      },
    );
  }
}
