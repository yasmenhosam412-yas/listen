import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

abstract class TalkerDataSource {
  Future<List<PodcastEpisodePublishModel>> getUserPublished();
  Future<void> deleteEpisode(String id);
  Future<void> updateEpisode(PodcastEpisodePublishModel episode);
}