import 'package:flutter/material.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/podcast_item_profile.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';

class ProfilePodcastGrid extends StatelessWidget {
  final List<PodcastSeriesModel> podcasts;
  final Function(EpisodeModel) onSelected;
  final bool isPlaying;
  final List<String> favoriteUuids;
  final ScrollController? scrollController;
  final Set<EpisodeModel> selectedPodcasts;

  const ProfilePodcastGrid({
    super.key,
    required this.podcasts,
    required this.onSelected,
    required this.isPlaying,
    required this.favoriteUuids,
    required this.selectedPodcasts,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      controller: scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: podcasts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemBuilder: (context, index) {
        final podcast = podcasts[index];
        if (podcast.episodes.isEmpty) {
          return const SizedBox.shrink();
        }
        final episode = podcast.episodes.first;
        final isSelected = selectedPodcasts.any((e) => e.uuid == episode.uuid);

        return PodcastItemProfile(
          podcast: episode,
          allEpisodes: podcast.episodes,
          onSelected: onSelected,
          podcastSelected: isSelected ? episode : null,
          favUUIDS: favoriteUuids,
        );
      },
    );
  }
}
