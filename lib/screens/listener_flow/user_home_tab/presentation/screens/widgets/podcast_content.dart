import 'package:flutter/material.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import '../../../data/models/popular_content_model.dart';

class PodcastContentSingle extends StatelessWidget {
  final List<EpisodeModel> episodes;
  final void Function(EpisodeModel episode, List<EpisodeModel> queueEpisodes)
      onSelected;
  final List<String> favUUIDS;
  final List<EpisodeModel> Function(EpisodeModel)? getAllEpisodesFor;
  final String? Function(EpisodeModel)? getSeriesUuidFor;
  final bool isPublished;
  final double? avgRating;
  final PodcastSeriesModel? podcastSeriesModel;

  const PodcastContentSingle({
    super.key,
    required this.episodes,
    required this.onSelected,
    this.favUUIDS = const [],
    this.getAllEpisodesFor,
    this.getSeriesUuidFor,
    required this.isPublished,
    this.avgRating,
    this.podcastSeriesModel,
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

          final seriesUuid = getSeriesUuidFor != null
              ? getSeriesUuidFor!(episode)
              : null;

          return SizedBox(
            width: 170,
            child: PodcastGridItem(
              podcast: episode,
              published: isPublished,
              allEpisodes: fullSeriesEpisodes,
              podcastSeriesUuid: seriesUuid,
              podcastSelected: null,
              favUUIDS: favUUIDS,
              onSelected: onSelected,
              avgRating:
                  avgRating ?? (episode.rating > 0 ? episode.rating : null),
              podcastSeriesModel: podcastSeriesModel,
              hideEpisodes: false,
            ),
          );
        },
      ),
    );
  }
}
