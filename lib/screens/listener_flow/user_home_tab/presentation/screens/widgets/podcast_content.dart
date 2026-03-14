import 'package:flutter/material.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import '../../../data/models/popular_content_model.dart';

class PodcastContentSingle extends StatelessWidget {
  final List<EpisodeModel> episodes;
  final Function(EpisodeModel) onSelected;
  final List<String> favUUIDS;
  final List<EpisodeModel> Function(EpisodeModel)? getAllEpisodesFor;
  final bool isPublished;
  final double? avgRating;

  const PodcastContentSingle({
    super.key,
    required this.episodes,
    required this.onSelected,
    this.favUUIDS = const [],
    this.getAllEpisodesFor, required this.isPublished,  this.avgRating,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.35,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: episodes.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final episode = episodes[index];

          final fullSeriesEpisodes = getAllEpisodesFor != null
              ? getAllEpisodesFor!(episode)
              : [episode];

          return SizedBox(
            width: 170,
            child: PodcastGridItem(
              podcast: episode,
              published: isPublished,
              allEpisodes: fullSeriesEpisodes,
              podcastSelected: null,
              favUUIDS: favUUIDS,
              onSelected: onSelected,
              avgRating: avgRating ?? (episode.rating > 0 ? episode.rating : null),
            ),
          );
        },
      ),
    );
  }
}
