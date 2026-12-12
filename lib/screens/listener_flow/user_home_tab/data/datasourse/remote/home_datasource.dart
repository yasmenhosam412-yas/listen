import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/user_catgeories.dart';
import '../../models/popular_content_model.dart';

abstract class HomeDataSource {
  Future<UserCategoriesEntity> getUserProfileCategories(String uid);

  Future<PopularContentModel> getPodcastByCategory(
    List<Genre> categories,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
  });

  Future<PopularContentModel> getPodcastByGenres(
    List<Genre> genres,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
  });

  Future<List<PodcastSeriesModel>> searchPodcasts(
    String keyword,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
  });

  Future<List<EpisodeModel>> searchEpisodes(
    String keyword,
    String lang, {
    int page = 1,
    int limitPerPage = 20,
  });

  Future<List<EpisodeModel>> getPodcastEpisodes(
    String uuid, {
    int page = 1,
    int limitPerPage = 25,
  });

  Future<EpisodeModel?> getPodcastEpisode(String uuid);

  Future<PodcastSeriesModel?> getPodcastSeries(String uuid);
  Future<EpisodeModel?> getPodcastDeep(String uid,String type,String channelId);

  Future<void> saveLastListen(
    String uid,
    EpisodeModel episode,
    Duration progress, {
    Duration? duration,
  });
  Future<Map<String, dynamic>?> getLastListen(String uid);

  Future<void> clearLastListen(String uid);
}
