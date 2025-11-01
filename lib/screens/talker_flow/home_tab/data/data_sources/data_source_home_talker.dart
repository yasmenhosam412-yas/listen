import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

abstract class DataSourceHomeTalker{
  Future<List<PodcastEpisodePublishModel>> publishEpisode(PodcastEpisodePublishModel podacstData);
}