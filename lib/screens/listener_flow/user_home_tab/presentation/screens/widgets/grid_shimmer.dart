import 'package:flutter/material.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import 'package:skeletonizer/skeletonizer.dart';

class GridShimmer extends StatelessWidget {
  const GridShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Skeletonizer(
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: 6,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.75,
          ),
          itemBuilder: (context, index) => PodcastGridItem(
            podcast: EpisodeModel(
              uuid: "uuid",
              title: "title",
              description: "description",
              audioUrl: "audioUrl",
              imageUrl: "https://picsum.photos/300/200",
            ),
            allEpisodes: [],
            onSelected: (podcast) {},
            podcastSelected: EpisodeModel(
              uuid: "uuid",
              title: "title",
              description: "description",
              audioUrl: "",
              imageUrl: "https://picsum.photos/300/200",
            ),
            favUUIDS: [],
            podcastSeriesModel: PodcastSeriesModel(
              uuid: "uuid",
              name: "name",
              description: "description",
              popularityRank: "popularityRank",
              imageUrl: "imageUrl",
              episodes: [],
              genres: [],
            ),
          ),
        ),
      ),
    );
  }
}
