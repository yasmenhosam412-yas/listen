import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

abstract class DataSourcePublished {
  Future<List<PodcastEpisodePublishModel>> getAllPublished();

  Future<void> makeStatics(
    String userId,
    String uuid,
    String field, {
    double? rating,
    String? comment,
    String? username,
    String? userID,
  });
}
