import 'package:flutter/material.dart';
import '../../../data/models/popular_content_model.dart';
import '../podcast_item.dart';

class PodcastGrid extends StatelessWidget {
  final List<PodcastSeriesModel> podcasts;
  final Function(EpisodeModel) onSelected;
  final bool isPlaying;
  final EpisodeModel? podcastSelected;
  final List<String> favoriteUuids;

  const PodcastGrid({
    super.key,
    required this.podcasts,
    required this.onSelected,
    required this.isPlaying,
    required this.podcastSelected,
    required this.favoriteUuids,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: podcasts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemBuilder: (context, index) {
        final podcast = podcasts[index];
        final episode = podcast.episodes.first;
        return PodcastGridItem(
          podcast: episode,
          allEpisodes: podcast.episodes,
          onSelected: onSelected,
          podcastSelected: episode,
          favUUIDS: favoriteUuids,
        );
      },
    );
  }
}
