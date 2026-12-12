import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/user_catgeories.dart';

import '../../data/models/popular_content_model.dart';
import '../entity/last_listen.dart';

abstract class HomeRepository {
  Future<Either<Failure, UserCategoriesEntity>> getUserProfile(String uid);

  Future<Either<Failure, PopularContentModel>> getPodcastByCategory(
    List<Genre> categories,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
    bool forceRefresh = false, // 🔵 Added
  });

  Future<Either<Failure, PopularContentModel>> getPodcastByGenres(
    List<Genre> genres,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
  });

  Future<Either<Failure, PopularContentModel?>> getCachedPopularPodcasts(
    String lang,
    int page,
  );

  Future<Either<Failure, List<PodcastSeriesModel>>> getSearchPodcast(
    String query,
    String lang,
  );

  Future<Either<Failure, List<EpisodeModel>>> searchEpisodes(
    String query,
    String lang,
  );

  Future<Either<Failure, List<EpisodeModel>>> getPodcastEpisodes(
    String uuid, {
    int page = 1,
    int limitPerPage = 25,
    bool forceRefresh = false, // 🔵 Added
  });

  Future<Either<Failure, List<EpisodeModel>?>> getCachedEpisodes(
    String uuid,
    int page, {
    int limitPerPage = 25,
  });

  Future<Either<Failure, EpisodeModel?>> getPodcastEpisode(String uuid);

  Future<Either<Failure, PodcastSeriesModel?>> getPodcastSeries(String uuid);

  Future<Either<Failure, void>> saveLastListen(
    String uid,
    EpisodeModel lastEpisode,
    Duration progress, {
    Duration? duration,
  });

  Future<Either<Failure, LastListenEntity>> getLastListen(String uid);

  Future<Either<Failure, List<LastListenEntity>>> getLastListenHistory(
    String uid,
  );

  Future<Either<Failure, List<LastListenEntity>>> removeLastListen(
    String uid,
    String episodeUuid,
  );

  Future<Either<Failure, void>> clearLastListen(String uid);
  Future<Either<Failure, EpisodeModel?>> getPodcastDeep(
    String uid,
    String type,
    String channelId,
  );

  Future<Either<Failure, void>> saveSearchHistory(String query);
  Future<Either<Failure, List<String>>> getSearchHistory();
  Future<Either<Failure, void>> clearSearchHistory();
  Future<Either<Failure, void>> removeSearchQuery(String query);
}
