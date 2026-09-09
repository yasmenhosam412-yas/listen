import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

import '../../../domain/entity/last_listen.dart';

abstract class LocalDataSourceHome {
  Future<void> saveLastListen(
    String uid,
    EpisodeModel lastEpisode,
    Duration progress, {
    Duration? duration,
  });

  Future<LastListenEntity> getLastListen(String uid);

  Future<List<LastListenEntity>> getLastListenHistory(String uid);

  Future<List<LastListenEntity>> removeLastListen(String uid, String episodeUuid);

  Future<void> clearLastListen(String uid);

  Future<PopularContentModel?> getCachedPodcasts(String key);
  Future<void> cachePodcasts(String key, PopularContentModel model);
  Future<bool> isPodcastsCacheFresh(String key, Duration ttl);

  Future<List<EpisodeModel>?> getCachedEpisodes(String key);
  Future<void> cacheEpisodes(String key, List<EpisodeModel> episodes);
  Future<bool> isEpisodesCacheFresh(String key, Duration ttl);

  Future<void> saveSearchHistory(String query);
  Future<List<String>> getSearchHistory();
  Future<void> clearSearchHistory();
  Future<void> removeSearchQuery(String query);
}
