import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_model.dart';

abstract class DataSourceHomeTalker {
  Future<List<PodcastEpisodePublishModel>> publishEpisode(
    PodcastEpisodePublishModel podacstData,
  );

  Future<void> createPodcast(PodcastModel podcastData);

  Future<void> updatePodcast(PodcastModel podcastData);

  Future<PodcastModel?> getPodcast();

  Future<void> deletePodcast();
}
