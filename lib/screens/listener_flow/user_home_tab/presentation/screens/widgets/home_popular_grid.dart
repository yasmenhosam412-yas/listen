import 'package:flutter/material.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';

import '../home_page_utils.dart';

class HomePopularGridSliver extends StatelessWidget {
  const HomePopularGridSliver({
    super.key,
    required this.seriesList,
    required this.favUuids,
    required this.onSelected,
  });

  final List<PodcastSeriesModel> seriesList;
  final List<String> favUuids;
  final void Function(EpisodeModel episode, List<EpisodeModel> queue)
      onSelected;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.72,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final series = seriesList[index];
            return PodcastGridItem(
              key: ValueKey('popular_${series.uuid}'),
              podcast: representativeEpisodeForSeries(series),
              published: false,
              allEpisodes: series.episodes,
              podcastSeriesUuid: series.uuid,
              podcastSelected: null,
              favUUIDS: favUuids,
              onSelected: onSelected,
              avgRating: series.avgRating > 0 ? series.avgRating : null,
              podcastSeriesModel: series,
              hideEpisodes: false,
            );
          },
          childCount: seriesList.length,
          addRepaintBoundaries: true,
        ),
      ),
    );
  }
}
