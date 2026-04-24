import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

abstract class DataSourcePublished {
  Future<List<PodcastSeriesModel>> getAllPublished({String? currentUserId});

  Future<void> makeStatics(
    String userId,
    String uuid,
    String field, {
    double? rating,
    String? comment,
    String? username,
    String? userID,
    EpisodeModel? episode,
  });
}
