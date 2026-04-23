import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

import '../../../domain/entity/last_listen.dart';

abstract class LocalDataSourceHome {
  Future<void> saveLastListen(
    String uid,
    EpisodeModel lastEpisode,
    Duration progress,
  );

  Future<LastListenEntity> getLastListen(String uid);

  Future<PopularContentModel?> getCachedPodcasts(String key);
  Future<void> cachePodcasts(String key, PopularContentModel model);

  Future<List<EpisodeModel>?> getCachedEpisodes(String key);
  Future<void> cacheEpisodes(String key, List<EpisodeModel> episodes);

  Future<void> saveSearchHistory(String query);
  Future<List<String>> getSearchHistory();
  Future<void> clearSearchHistory();
  Future<void> removeSearchQuery(String query);
}
